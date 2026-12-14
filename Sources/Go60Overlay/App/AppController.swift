import AppKit
import Go60OverlayCore
import SwiftUI
import UniformTypeIdentifiers

/// Owns the app's state and wires keyboard input to the overlay.
@MainActor
@Observable
final class AppController {
    enum Mode: Equatable {
        case hidden
        /// Opened by the user: has keyboard focus, key presses are tested here and go nowhere else.
        case interactive
        /// Shown while a layer key is held: display only, focus stays in the current app.
        case peek(layer: String)
    }

    let preferences = Preferences()
    let keyLabels: KeyLabels

    init(keyLabels: KeyLabels = KeyLabels()) {
        self.keyLabels = keyLabels
    }
    private(set) var keymap: Keymap?
    private(set) var mode = Mode.hidden
    private(set) var session = TypingSession()
    var status: String?
    var setup: SetupWizard?

    private let monitor = KeyMonitor()
    private var panel: OverlayPanel?
    private var previousApp: NSRunningApplication?
    private var doubleTap = DoubleTapDetector()
    private var peek = LayerPeekStateMachine()
    private var peekTimer: Task<Void, Never>?

    var hasAccessibility: Bool { monitor.isTrusted }

    // MARK: Lifecycle

    func start() {
        panel = OverlayPanel(content: OverlayView(controller: self))
        loadStoredKeymap()
        monitor.start(global: { [weak self] in self?.handleGlobal($0) },
                      local: { [weak self] in self?.handleLocal($0) ?? false })
        if preferences.doubleTapOptionEnabled, !monitor.isTrusted { monitor.requestAccess() }
        registerPeekSignals()
        if keymap != nil, !preferences.setupCompleted { startSetup() }
    }

    // MARK: Overlay

    var displayedLayer: Int {
        get { session.displayedLayer }
        set { session.displayedLayer = newValue }
    }

    func toggleOverlay() {
        if mode == .interactive { hideOverlay() } else { showOverlay() }
    }

    func showOverlay() {
        peekTimer?.cancel()
        peek.reset()
        if let front = NSWorkspace.shared.frontmostApplication, front != .current { previousApp = front }
        session.reset()
        mode = .interactive
        panel?.present(interactive: true)
    }

    func hideOverlay() {
        if setup != nil { finishSetup() }
        mode = .hidden
        session.reset()
        panel?.orderOut(nil)
        if let app = previousApp, !app.isTerminated { app.activate() }  // give focus back
    }

    // MARK: Keymap

    func chooseKeymap() {
        if mode == .interactive { hideOverlay() }
        NSApp.activate()
        let panel = NSOpenPanel()
        panel.title = "Choose a ZMK .keymap file"
        panel.allowedContentTypes = [UTType(filenameExtension: "keymap") ?? .data]
        panel.allowsOtherFileTypes = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let text = try String(contentsOf: url, encoding: .utf8)
            keymap = try KeymapParser.parse(text)
            try preferences.storeKeymap(text)
            status = nil
        } catch {
            status = "Couldn't load \(url.lastPathComponent): \(error.localizedDescription)"
        }
    }

    func loadStoredKeymap() {
        guard let text = try? String(contentsOf: preferences.keymapURL, encoding: .utf8) else { return }
        do {
            keymap = try KeymapParser.parse(text)
        } catch {
            status = "The saved keymap couldn't be read: \(error.localizedDescription)"
        }
    }

    func reportBug() {
        BugReport.open(.init(keymap: keymap,
                             learnedLayers: preferences.peekSignals.compactMap(\.layer),
                             hasAccessibility: hasAccessibility,
                             doubleTapEnabled: preferences.doubleTapOptionEnabled,
                             peekDelay: preferences.peekDelay,
                             lastError: status))
    }

    func copyFirmwareSnippet() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(FirmwareSnippet.peekBehaviors, forType: .string)
    }

    // MARK: Input

    private func handleGlobal(_ event: InputEvent) {
        if preferences.doubleTapOptionEnabled, doubleTap.handle(event) { toggleOverlay() }
        if isOtherKeyPress(event) { apply(peek.otherKeyPressed(at: event.timestamp)) }
    }

    /// Events while the overlay has focus. Returns true to consume the event.
    private func handleLocal(_ event: InputEvent) -> Bool {
        guard mode == .interactive, panel?.isKeyWindow == true else { return false }
        if setup != nil {
            if event.kind == .keyDown { setup?.keyPressed(event, keymap: keymap) }
            return true
        }
        if preferences.doubleTapOptionEnabled, doubleTap.handle(event) {
            hideOverlay()
            return true
        }
        if let keymap { session.handle(event, keymap: keymap) }
        return true
    }

    private func isOtherKeyPress(_ event: InputEvent) -> Bool {
        switch event.kind {
        case .keyDown: !preferences.peekSignals.contains { $0.keyCode == event.keyCode }
        case .systemDefined: true
        case .flagsChanged: event.modifierTransition?.isDown == true
        case .keyUp: false
        }
    }

    // MARK: Layer peek

    func registerPeekSignals() {
        HotKeys.shared.unregisterAll()
        for signal in preferences.peekSignals {
            HotKeys.shared.register(keyCode: signal.keyCode, modifierFlags: signal.modifierFlags) { [weak self] in
                self?.peekSignal(signal)
            }
        }
    }

    private func peekSignal(_ signal: PeekSignal) {
        guard setup == nil, let keymap else { return }
        if mode == .interactive {  // overlay already open: just switch the shown layer
            displayedLayer = signal.layer.flatMap(keymap.layerIndex(named:)) ?? 0
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        peek.delay = preferences.peekDelay
        apply(signal.layer.map { peek.layerPressed($0, at: now) } ?? peek.layerReleased())
    }

    private func apply(_ commands: [LayerPeekStateMachine.Command]) {
        for command in commands {
            switch command {
            case .schedule(let seconds, let generation):
                peekTimer?.cancel()
                peekTimer = Task { [weak self] in
                    try? await Task.sleep(for: .seconds(seconds))
                    guard !Task.isCancelled, let self else { return }
                    self.apply(self.peek.delayElapsed(generation: generation))
                }
            case .show(let layer):
                guard mode != .interactive, let index = keymap?.layerIndex(named: layer) else { continue }
                session.displayedLayer = index
                mode = .peek(layer: layer)
                panel?.present(interactive: false)
            case .hide:
                guard case .peek = mode else { continue }
                mode = .hidden
                session.displayedLayer = 0
                panel?.orderOut(nil)
            }
        }
    }

    // MARK: Setup wizard

    func startSetup() {
        guard let keymap else { return }
        HotKeys.shared.unregisterAll()  // let the signals reach the wizard
        setup = SetupWizard(targets: keymap.baseLayerKeys)
        if mode != .interactive { showOverlay() }
    }

    func finishSetup() {
        if let learned = setup?.learnedSignals, !learned.isEmpty {
            let relearned = Set(learned.compactMap(\.layer))
            let kept = preferences.peekSignals.filter { $0.layer.map { !relearned.contains($0) } ?? false }
            preferences.peekSignals = Array(Set(learned + kept))
        }
        preferences.setupCompleted = true
        setup = nil
        registerPeekSignals()
    }
}

#if DEBUG
/// Debug-only hooks used by `Demo` to script the overlay without a real keyboard.
extension AppController {
    func demoLoad(_ keymap: Keymap) {
        self.keymap = keymap
        mode = .interactive
    }

    func demoInput(_ event: InputEvent) {
        if let keymap { session.handle(event, keymap: keymap) }
    }

    func demoPeek(_ layer: String?) {
        session.reset()
        mode = layer.map { .peek(layer: $0) } ?? .interactive
        session.displayedLayer = layer.flatMap { keymap?.layerIndex(named: $0) } ?? 0
    }
}
#endif
