import AppKit
import Carbon
import Go60OverlayCore

/// System-wide hot keys (Carbon). Keys registered here are consumed: other apps never receive them.
@MainActor
final class HotKeys {
    static let shared = HotKeys()

    private var handlers: [UInt32: () -> Void] = [:]
    private var references: [EventHotKeyRef] = []
    private var nextID: UInt32 = 1

    private init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hotKeyID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
            let id = hotKeyID.id
            MainActor.assumeIsolated { HotKeys.shared.handlers[id]?() }  // Carbon calls back on the main thread
            return noErr
        }, 1, &spec, nil, nil)
    }

    @discardableResult
    func register(keyCode: UInt16, modifierFlags: UInt, handler: @escaping () -> Void) -> Bool {
        var reference: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x4736_304F), id: nextID)  // "G60O"
        guard RegisterEventHotKey(UInt32(keyCode), Self.carbonModifiers(modifierFlags), id,
                                  GetApplicationEventTarget(), 0, &reference) == noErr,
              let reference else { return false }
        handlers[nextID] = handler
        references.append(reference)
        nextID += 1
        return true
    }

    func unregisterAll() {
        references.forEach { UnregisterEventHotKey($0) }
        references.removeAll()
        handlers.removeAll()
    }

    private static func carbonModifiers(_ flags: UInt) -> UInt32 {
        let flags = NSEvent.ModifierFlags(rawValue: flags)
        var carbon: UInt32 = 0
        if flags.contains(.command) { carbon |= UInt32(cmdKey) }
        if flags.contains(.option) { carbon |= UInt32(optionKey) }
        if flags.contains(.control) { carbon |= UInt32(controlKey) }
        if flags.contains(.shift) { carbon |= UInt32(shiftKey) }
        return carbon
    }
}
