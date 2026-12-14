/// A platform-neutral keyboard event (built from `NSEvent` by the app), so the input logic is testable.
public struct InputEvent: Sendable {
    public enum Kind: Sendable { case keyDown, keyUp, flagsChanged, systemDefined }

    public var kind: Kind
    public var keyCode: UInt16
    /// Modifiers active after this event.
    public var modifiers: Set<Modifier>
    /// Raw `NSEvent.modifierFlags` bits; the low bits tell left and right modifiers apart.
    public var rawFlags: UInt
    public var characters: String?
    public var isRepeat: Bool
    /// Seconds, monotonic (`NSEvent.timestamp` / system uptime).
    public var timestamp: Double

    public init(kind: Kind, keyCode: UInt16 = 0, modifiers: Set<Modifier> = [], rawFlags: UInt = 0,
                characters: String? = nil, isRepeat: Bool = false, timestamp: Double) {
        self.kind = kind
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.rawFlags = rawFlags
        self.characters = characters
        self.isRepeat = isRepeat
        self.timestamp = timestamp
    }

    /// For `flagsChanged`: the modifier key that changed and whether it went down.
    public var modifierTransition: (key: ModifierKey, isDown: Bool)? {
        guard kind == .flagsChanged, let key = ModifierKey.forKeyCode(keyCode) else { return nil }
        return (key, rawFlags & key.deviceMask != 0)
    }
}
