import AppKit
import Go60OverlayCore

/// Opens a pre-filled GitHub issue. Only technical context is included (versions, keyboard model,
/// settings) — never the keymap file, typed text, file paths or input sources. The user sees and can
/// edit everything on GitHub before submitting.
enum BugReport {
    static let repository = "kustrun/go60-overlay"

    struct Context {
        var keymap: Keymap?
        var learnedLayers: [String]
        var hasAccessibility: Bool
        var doubleTapEnabled: Bool
        var peekDelay: Double
        var lastError: String?
    }

    static func open(_ context: Context) {
        var components = URLComponents(string: "https://github.com/\(repository)/issues/new")!
        components.queryItems = [
            URLQueryItem(name: "labels", value: "bug"),
            URLQueryItem(name: "title", value: "Bug: "),
            URLQueryItem(name: "body", value: body(context)),
        ]
        if let url = components.url { NSWorkspace.shared.open(url) }
    }

    static func body(_ context: Context) -> String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "development build"
        let system = ProcessInfo.processInfo.operatingSystemVersionString
        #if arch(arm64)
        let architecture = "Apple silicon"
        #else
        let architecture = "Intel"
        #endif
        let keymap = context.keymap.map {
            "\($0.model.displayName), \($0.layers.count) layers (\($0.layers.map(\.name).joined(separator: ", ")))"
        } ?? "none loaded"

        return """
            ### What happened?


            ### What did you expect?


            ### Steps to reproduce
            1. 

            ---
            <details><summary>Technical details (added automatically, no personal data)</summary>

            | | |
            |---|---|
            | App | \(version) |
            | macOS | \(system), \(architecture) |
            | Keymap | \(keymap) |
            | Learned layer keys | \(context.learnedLayers.isEmpty ? "none" : context.learnedLayers.sorted().joined(separator: ", ")) |
            | Accessibility | \(context.hasAccessibility ? "granted" : "not granted") |
            | Double-tap ⌥ | \(context.doubleTapEnabled ? "on" : "off") |
            | Pop-up delay | \(context.peekDelay.formatted()) s |
            | Last error | \(context.lastError ?? "none") |

            </details>
            """
    }
}
