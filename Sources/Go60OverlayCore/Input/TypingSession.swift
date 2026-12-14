/// State of the overlay's test area: which keys are down, which layer is shown, what was typed.
public struct TypingSession: Sendable {
    public private(set) var pressedPositions: Set<Int> = []
    public var displayedLayer = 0
    public private(set) var typedText = ""
    /// Most recent first, e.g. `SymbolNav + Y  →  (`.
    public private(set) var log: [String] = []

    /// Modifiers held by the user (not added by the keyboard), with the time they went down.
    private var heldSince: [Modifier: Double] = [:]
    private var positionsByKeyCode: [UInt16: Int] = [:]

    public static let impliedModifierWindow = 0.03
    public static let maxTypedLength = 400
    public static let maxLogLines = 5

    public init() {}

    public mutating func reset() { self = TypingSession() }

    /// Feed a key event. `printable` is the text it types (nil for shortcuts and non-printing keys).
    public mutating func handle(_ event: InputEvent, keymap: Keymap) {
        let resolver = KeyEventResolver(keymap: keymap)
        switch event.kind {
        case .flagsChanged: handleModifier(event, resolver: resolver)
        case .keyDown: handleKeyDown(event, keymap: keymap, resolver: resolver)
        case .keyUp:
            if let position = positionsByKeyCode.removeValue(forKey: event.keyCode) { pressedPositions.remove(position) }
        case .systemDefined: break
        }
    }

    private mutating func handleModifier(_ event: InputEvent, resolver: KeyEventResolver) {
        guard let (key, isDown) = event.modifierTransition else { return }
        if isDown {
            if heldSince[key.modifier] == nil { heldSince[key.modifier] = event.timestamp }
            if let match = resolver.resolve(macKeyCode: key.keyCode, modifiers: [], impliedModifiers: [],
                                            preferredLayer: displayedLayer) {
                press(match.position, keyCode: key.keyCode)
            }
        } else {
            if !event.modifiers.contains(key.modifier) { heldSince[key.modifier] = nil }
            release(keyCode: key.keyCode)
        }
    }

    private mutating func handleKeyDown(_ event: InputEvent, keymap: Keymap, resolver: KeyEventResolver) {
        let implied = event.modifiers.filter { modifier in
            guard let since = heldSince[modifier] else { return true }
            return event.timestamp - since < Self.impliedModifierWindow
        }
        let held = event.modifiers.subtracting(implied)
        // Modifiers the keyboard added itself aren't keys being held: un-highlight them.
        for key in ModifierKey.all where implied.contains(key.modifier) { release(keyCode: key.keyCode) }

        let printable = Self.printableText(event)
        let output = printable.map { $0 == " " ? "space" : $0 }
            ?? event.modifiers.symbols + KeyCodes.label(forMacKeyCode: event.keyCode)

        if let match = resolver.resolve(macKeyCode: event.keyCode, modifiers: event.modifiers,
                                        impliedModifiers: implied, preferredLayer: displayedLayer) {
            press(match.position, keyCode: event.keyCode)
            let staysOnLayer = match.layer == 0 && displayedLayer != 0
                && keymap.layers[displayedLayer].bindings.indices.contains(match.position)
                && keymap.layers[displayedLayer].bindings[match.position].isTransparent
            if !staysOnLayer { displayedLayer = match.layer }
            if !event.isRepeat {
                let keyName = keymap.layers[0].bindings[safe: match.position]?.label ?? "?"
                let layerPart = match.layer == 0 ? "" : keymap.layers[match.layer].name + " + "
                addLog("\(layerPart)\(held.symbols)\(keyName)  →  \(output)")
            }
        } else if !event.isRepeat {
            addLog("\(output)  (not on this keymap)")
        }
        updateTypedText(event, printable: printable)
    }

    private mutating func press(_ position: Int, keyCode: UInt16) {
        pressedPositions.insert(position)
        positionsByKeyCode[keyCode] = position
    }

    private mutating func release(keyCode: UInt16) {
        if let position = positionsByKeyCode.removeValue(forKey: keyCode) { pressedPositions.remove(position) }
    }

    private mutating func updateTypedText(_ event: InputEvent, printable: String?) {
        if event.modifiers.contains(.command) || event.modifiers.contains(.control) { return }
        switch event.keyCode {
        case 51: if !typedText.isEmpty { typedText.removeLast() }
        case 36, 76: typedText += "\n"
        case 48: typedText += "    "
        default: if let printable { typedText += printable }
        }
        if typedText.count > Self.maxTypedLength { typedText = String(typedText.suffix(Self.maxTypedLength)) }
    }

    private mutating func addLog(_ line: String) {
        log.insert(line, at: 0)
        if log.count > Self.maxLogLines { log.removeLast() }
    }

    /// The text a key event types, or nil for shortcuts and non-printing keys (arrows, F-keys …).
    public static func printableText(_ event: InputEvent) -> String? {
        if event.modifiers.contains(.command) || event.modifiers.contains(.control) { return nil }
        guard let characters = event.characters, let scalar = characters.unicodeScalars.first else { return nil }
        let value = scalar.value
        if value < 0x20 || value == 0x7F || (0xF700...0xF8FF).contains(value) { return nil }
        return characters
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
