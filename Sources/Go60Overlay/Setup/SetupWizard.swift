import Go60OverlayCore
import Observation

/// Learns which hidden key the keyboard sends for each layer key: the user holds the key, then lets go.
@MainActor
@Observable
final class SetupWizard {
    enum Phase: Equatable { case waitingForPress, waitingForRelease, noSignal, done }

    let targets: [(layer: String, position: Int)]
    private(set) var step = 0
    private(set) var phase = Phase.waitingForPress
    private(set) var note: String?
    private(set) var learnedSignals: [PeekSignal] = []

    private var pendingPress: PeekSignal?
    private var timer: Task<Void, Never>?

    init(targets: [(layer: String, position: Int)]) {
        self.targets = targets
        beginStep()
    }

    var current: (layer: String, position: Int)? { targets.indices.contains(step) ? targets[step] : nil }

    func keyPressed(_ event: InputEvent, keymap: Keymap?) {
        guard !event.isRepeat, let layer = current?.layer else { return }
        let signal = PeekSignal(keyCode: event.keyCode, modifierFlags: event.shortcutFlags, layer: nil)
        switch phase {
        case .waitingForPress, .noSignal:
            if let keymap, KeyEventResolver(keymap: keymap).resolve(
                macKeyCode: event.keyCode, modifiers: event.modifiers, impliedModifiers: event.modifiers) != nil {
                note = "That's a regular key. Press and hold the \(layer) key instead."
                return
            }
            pendingPress = PeekSignal(keyCode: signal.keyCode, modifierFlags: signal.modifierFlags, layer: layer)
            phase = .waitingForRelease
            note = nil
            schedule(after: 6) { $0.learn(release: nil) }  // no release signal: keep the press anyway
        case .waitingForRelease:
            if signal.keyCode != pendingPress?.keyCode { learn(release: signal) }
        case .done:
            break
        }
    }

    func skip() { advance() }

    func retry() { beginStep() }

    // MARK: Private

    private func beginStep() {
        pendingPress = nil
        note = nil
        guard current != nil else {
            phase = .done
            timer?.cancel()
            return
        }
        phase = .waitingForPress
        schedule(after: 8) { wizard in
            if wizard.phase == .waitingForPress { wizard.phase = .noSignal }
        }
    }

    private func learn(release: PeekSignal?) {
        guard let pendingPress else { return }
        learnedSignals.append(pendingPress)
        if let release, !learnedSignals.contains(release) { learnedSignals.append(release) }
        advance()
    }

    private func advance() {
        step += 1
        beginStep()
    }

    private func schedule(after seconds: Double, _ action: @escaping @MainActor (SetupWizard) -> Void) {
        timer?.cancel()
        timer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
    }
}
