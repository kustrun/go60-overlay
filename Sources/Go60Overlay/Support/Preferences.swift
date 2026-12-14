import Foundation
import Go60OverlayCore

/// User settings, stored in `UserDefaults`. The loaded keymap is copied into Application Support so the
/// app never needs access to Documents or Downloads after the user picked the file once.
@MainActor
@Observable
final class Preferences {
    private let defaults = UserDefaults.standard

    var peekSignals: [PeekSignal] {
        didSet { defaults.set(try? JSONEncoder().encode(peekSignals), forKey: Key.peekSignals) }
    }
    var peekDelay: Double {
        didSet { defaults.set(peekDelay, forKey: Key.peekDelay) }
    }
    var doubleTapOptionEnabled: Bool {
        didSet { defaults.set(doubleTapOptionEnabled, forKey: Key.doubleTapOption) }
    }
    var setupCompleted: Bool {
        didSet { defaults.set(setupCompleted, forKey: Key.setupCompleted) }
    }

    init() {
        peekSignals = defaults.data(forKey: Key.peekSignals)
            .flatMap { try? JSONDecoder().decode([PeekSignal].self, from: $0) } ?? []
        peekDelay = defaults.object(forKey: Key.peekDelay) as? Double ?? 0.6
        doubleTapOptionEnabled = defaults.object(forKey: Key.doubleTapOption) as? Bool ?? true
        setupCompleted = defaults.bool(forKey: Key.setupCompleted)
    }

    /// The app's private copy of the user's keymap.
    let keymapURL: URL = URL.applicationSupportDirectory
        .appending(path: "Go60Overlay", directoryHint: .isDirectory)
        .appending(path: "current.keymap")

    func storeKeymap(_ text: String) throws {
        try FileManager.default.createDirectory(at: keymapURL.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        try text.write(to: keymapURL, atomically: true, encoding: .utf8)
    }

    private enum Key {
        static let peekSignals = "peekSignals"
        static let peekDelay = "peekDelay"
        static let doubleTapOption = "doubleTapOptionEnabled"
        static let setupCompleted = "setupCompleted"
    }
}
