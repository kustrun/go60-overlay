import SwiftUI

/// One question: what went wrong? Technical details are attached automatically and the issue opens on GitHub.
struct BugReportView: View {
    let context: BugReport.Context
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var description = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What went wrong?").font(.headline)
            TextEditor(text: $description)
                .font(.body)
                .frame(minHeight: 110)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
            DisclosureGroup("Also included: technical details (no personal data)") {
                Text(context.details).font(.caption.monospaced()).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.caption)
            HStack {
                Text("You can review everything on GitHub before submitting.")
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Cancel", action: close).keyboardShortcut(.cancelAction)
                Button("Continue on GitHub") {
                    BugReport.openOnGitHub(description: trimmed, context: context)
                    close()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(trimmed.isEmpty)
            }
        }
        .padding(18)
        .frame(width: 440, height: 300)
    }

    private var trimmed: String { description.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func close() {
        description = ""
        dismissWindow()
    }
}
