import AppKit
import Go60OverlayCore

/// Watches the keyboard: globally (keys typed in other apps; needs Accessibility permission) and locally
/// (keys typed into the overlay, which the local handler may consume).
@MainActor
final class KeyMonitor {
    private var globalMonitor: Any?
    private var localMonitor: Any?

    var isTrusted: Bool { AXIsProcessTrusted() }

    func requestAccess() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    func start(global: @escaping @MainActor (InputEvent) -> Void,
               local: @escaping @MainActor (InputEvent) -> Bool) {
        stop()
        let mask: NSEvent.EventTypeMask = [.keyDown, .keyUp, .flagsChanged, .systemDefined]
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: mask) { event in
            guard let input = InputEvent(event) else { return }
            MainActor.assumeIsolated { global(input) }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: mask) { event in
            guard let input = InputEvent(event) else { return event }
            return MainActor.assumeIsolated { local(input) } ? nil : event
        }
    }

    func stop() {
        [globalMonitor, localMonitor].compactMap { $0 }.forEach(NSEvent.removeMonitor)
        globalMonitor = nil
        localMonitor = nil
    }
}
