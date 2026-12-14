import AppKit
import Go60OverlayCore

/// Bug reports: the user writes one sentence; the app adds technical details (never the keymap file,
/// typed text, file paths or input sources) and sends both to an anonymous relay (see `relay/`).
/// Without a relay configured it opens a pre-filled GitHub issue instead.
enum BugReport {
    static let repository = "kustrun/go60-overlay"

    /// Set at build time (`BUG_REPORT_URL`), stored in Info.plist.
    static var relay: URL? {
        (Bundle.main.object(forInfoDictionaryKey: "BugReportRelay") as? String)
            .flatMap { $0.isEmpty ? nil : URL(string: $0) }
    }

    struct Context {
        var keymap: Keymap?
        var learnedLayers: [String]
        var hasAccessibility: Bool
        var doubleTapEnabled: Bool
        var peekDelay: Double
        var lastError: String?

        /// Shown to the user before sending.
        var details: String {
            let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
            #if arch(arm64)
            let architecture = "Apple silicon"
            #else
            let architecture = "Intel"
            #endif
            let keymap = keymap.map {
                "\($0.model.displayName), \($0.layers.count) layers (\($0.layers.map(\.name).joined(separator: ", ")))"
            } ?? "none loaded"
            return """
                App: \(version)
                macOS: \(ProcessInfo.processInfo.operatingSystemVersionString), \(architecture)
                Keymap: \(keymap)
                Learned layer keys: \(learnedLayers.isEmpty ? "none" : learnedLayers.sorted().joined(separator: ", "))
                Accessibility: \(hasAccessibility ? "granted" : "not granted")
                Double-tap ⌥: \(doubleTapEnabled ? "on" : "off"), pop-up delay \(peekDelay.formatted()) s
                Last error: \(lastError ?? "none")
                """
        }
    }

    /// Sends the report anonymously. Returns the new issue's address.
    static func send(description: String, context: Context) async throws -> URL? {
        guard let relay else { throw URLError(.unsupportedURL) }
        var request = URLRequest(url: relay)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["description": description, "details": context.details])
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 201 else { throw URLError(.badServerResponse) }
        return (try? JSONDecoder().decode([String: String].self, from: data))?["url"].flatMap(URL.init(string:))
    }

    /// Fallback: a pre-filled issue on GitHub (needs a GitHub account).
    static func openOnGitHub(description: String, context: Context) {
        var components = URLComponents(string: "https://github.com/\(repository)/issues/new")!
        components.queryItems = [
            URLQueryItem(name: "labels", value: "bug"),
            URLQueryItem(name: "title", value: "Bug report: \(description.split(separator: "\n").first ?? "")"),
            URLQueryItem(name: "body", value: "\(description)\n\n<details><summary>Technical details</summary>\n\n```\n\(context.details)\n```\n</details>"),
        ]
        if let url = components.url { NSWorkspace.shared.open(url) }
    }
}
