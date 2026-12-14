import AppKit
import Carbon
import Go60OverlayCore

/// Labels keys for the active macOS input source, so e.g. a German layout shows `Z` where US shows `Y`.
@MainActor
@Observable
final class KeyLabels {
    private var cache: [Int: String] = [:]
    private var observer: NSObjectProtocol?
    private let followsInputSource: Bool

    /// - Parameter followsInputSource: false keeps the keymap's US labels (used for screenshots).
    init(followsInputSource: Bool = true) {
        self.followsInputSource = followsInputSource
        observer = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String),
            object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.cache.removeAll() }
        }
    }

    /// The legend for a key action, or nil to keep the keymap's US label (shortcuts, non-printing keys).
    func label(for action: KeyAction?, shifted: Bool = false) -> String? {
        guard followsInputSource, let action, let code = action.macKeyCode, action.modifiers.isSubset(of: [.shift]),
              ModifierKey.forKeyCode(code) == nil else { return nil }
        let shift = shifted || action.modifiers.contains(.shift)
        let key = Int(code) << 1 | (shift ? 1 : 0)
        if let cached = cache[key] { return cached.isEmpty ? nil : cached }
        let text = Self.translate(code, shift: shift) ?? ""
        cache[key] = text
        return text.isEmpty ? nil : text
    }

    private static func translate(_ keyCode: UInt16, shift: Bool) -> String? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes { buffer in
            UCKeyTranslate(buffer.bindMemory(to: UCKeyboardLayout.self).baseAddress, keyCode,
                           UInt16(kUCKeyActionDisplay), shift ? UInt32(shiftKey >> 8) : 0, UInt32(LMGetKbdType()),
                           OptionBits(kUCKeyTranslateNoDeadKeysBit), &deadKeys, characters.count, &length, &characters)
        }
        guard status == noErr, length > 0 else { return nil }
        let text = String(utf16CodeUnits: characters, count: length)
        guard let scalar = text.unicodeScalars.first, scalar.value >= 0x21, scalar.value != 0x7F,
              !(0xF700...0xF8FF).contains(scalar.value)
        else { return nil }
        return text.count == 1 && text.lowercased() != text.uppercased() ? text.uppercased() : text
    }
}
