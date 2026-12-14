import Foundation

/// A key press a binding sends to the computer, e.g. `LG(LS(Z))` = ⇧⌘Z.
public struct KeyAction: Hashable, Sendable {
    /// Canonical ZMK key name, e.g. `N9`, `LGUI`, `C_VOL_UP`.
    public let name: String
    /// Modifiers the binding adds itself (via `LS(…)`, `LG(…)` or shifted names like `LPAR`).
    public let modifiers: Set<Modifier>

    public init(name: String, modifiers: Set<Modifier> = []) {
        self.name = name
        self.modifiers = modifiers
    }

    /// Parses a ZMK key expression such as `A`, `LS(N9)`, `LG(LA(LS(V)))` or `LPAR`.
    public init(expression: String) {
        let modifierFunctions: [String: Modifier] = [
            "LS": .shift, "RS": .shift, "LC": .control, "RC": .control,
            "LA": .option, "RA": .option, "LG": .command, "RG": .command,
        ]
        var text = expression.trimmingCharacters(in: .whitespaces)
        var modifiers = Set<Modifier>()
        while text.hasSuffix(")"), let open = text.firstIndex(of: "("),
              let modifier = modifierFunctions[String(text[..<open])] {
            modifiers.insert(modifier)
            text = String(text[text.index(after: open)..<text.index(before: text.endIndex)])
        }
        let canonical = KeyCodes.canonicalize(text)
        if canonical.addsShift { modifiers.insert(.shift) }
        self.init(name: canonical.name, modifiers: modifiers)
    }

    /// macOS virtual key code, if macOS delivers this key as a key event.
    public var macKeyCode: UInt16? { KeyCodes.info(name)?.macKeyCode }

    /// Whether ZMK knows this key name (false for unresolved macros or typos).
    public var isKnown: Bool { KeyCodes.info(name) != nil }

    /// US-layout label, e.g. `(` for Shift+9 and `⇧⌘Z` for redo.
    public var label: String {
        if modifiers == [.shift], let shifted = KeyCodes.shiftedLabel(name) { return shifted }
        return modifiers.symbols + (KeyCodes.info(name)?.label ?? name)
    }

    /// What Shift + this key types (only for plain keys), e.g. `@` for `N2`.
    public var shiftedLabel: String? { modifiers.isEmpty ? KeyCodes.shiftedLabel(name) : nil }

    /// True for a bare modifier key such as `LSHFT`.
    public var isModifierKey: Bool { macKeyCode.flatMap(ModifierKey.forKeyCode) != nil }
}
