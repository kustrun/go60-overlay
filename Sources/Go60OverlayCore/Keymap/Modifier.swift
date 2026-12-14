/// A keyboard modifier, ordered the way macOS displays them (⌃⌥⇧⌘).
public enum Modifier: Int, CaseIterable, Comparable, Hashable, Sendable {
    case control, option, shift, command

    public var symbol: String {
        switch self {
        case .control: "⌃"
        case .option: "⌥"
        case .shift: "⇧"
        case .command: "⌘"
        }
    }

    public static func < (lhs: Modifier, rhs: Modifier) -> Bool { lhs.rawValue < rhs.rawValue }
}

extension Set where Element == Modifier {
    /// The modifiers as macOS symbols, e.g. `⌥⇧⌘`.
    public var symbols: String { sorted().map(\.symbol).joined() }
}

/// A physical modifier key as macOS reports it: its virtual key code, which modifier it is,
/// and its device-dependent flag bit (distinguishes left and right).
public struct ModifierKey: Hashable, Sendable {
    public let keyCode: UInt16
    public let modifier: Modifier
    public let deviceMask: UInt

    public static let all: [ModifierKey] = [
        .init(keyCode: 59, modifier: .control, deviceMask: 0x0001),
        .init(keyCode: 62, modifier: .control, deviceMask: 0x2000),
        .init(keyCode: 56, modifier: .shift, deviceMask: 0x0002),
        .init(keyCode: 60, modifier: .shift, deviceMask: 0x0004),
        .init(keyCode: 58, modifier: .option, deviceMask: 0x0020),
        .init(keyCode: 61, modifier: .option, deviceMask: 0x0040),
        .init(keyCode: 55, modifier: .command, deviceMask: 0x0008),
        .init(keyCode: 54, modifier: .command, deviceMask: 0x0010),
    ]

    private static let byKeyCode = Dictionary(uniqueKeysWithValues: all.map { ($0.keyCode, $0) })

    public static func forKeyCode(_ keyCode: UInt16) -> ModifierKey? { byKeyCode[keyCode] }
}
