import AppKit
import Go60OverlayCore

extension InputEvent {
    init?(_ event: NSEvent) {
        let kind: Kind
        switch event.type {
        case .keyDown: kind = .keyDown
        case .keyUp: kind = .keyUp
        case .flagsChanged: kind = .flagsChanged
        case .systemDefined: kind = .systemDefined
        default: return nil
        }
        let flags = event.modifierFlags
        var modifiers = Set<Modifier>()
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.command) { modifiers.insert(.command) }
        let isKey = kind == .keyDown || kind == .keyUp
        self.init(kind: kind,
                  keyCode: kind == .systemDefined ? 0 : event.keyCode,
                  modifiers: modifiers,
                  rawFlags: flags.rawValue,
                  characters: isKey ? event.characters : nil,
                  isRepeat: isKey && event.isARepeat,
                  timestamp: event.timestamp)
    }

    /// The four standard modifiers as `NSEvent.ModifierFlags` bits (for matching peek signals).
    var shortcutFlags: UInt {
        rawFlags & NSEvent.ModifierFlags([.shift, .control, .option, .command]).rawValue
    }
}
