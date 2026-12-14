import SwiftUI

/// One question, one button: what went wrong? Technical details are attached automatically.
struct BugReportView: View {
    let context: BugReport.Context
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var description = ""
    @State private var state = SendState.editing

    private enum SendState: Equatable { case editing, sending, sent(URL?), failed }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch state {
            case .sent(let url):
                Label("Thanks! Your report was sent.", systemImage: "checkmark.circle.fill").font(.headline)
                if let url { Link("View it on GitHub", destination: url) }
                Spacer()
                HStack { Spacer(); Button("Done") { close() }.keyboardShortcut(.defaultAction) }
            default:
                Text("What went wrong?").font(.headline)
                TextEditor(text: $description)
                    .font(.body)
                    .frame(minHeight: 110)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
                DisclosureGroup("Also sent: technical details (no personal data)") {
                    Text(context.details).font(.caption.monospaced()).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.caption)
                if state == .failed {
                    Text("Couldn't send the report. You can send it through GitHub instead.")
                        .font(.caption).foregroundStyle(.red)
                }
                HStack {
                    Text(BugReport.relay == nil ? "Opens GitHub to send." : "Sent anonymously. No account needed.")
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancel") { close() }.keyboardShortcut(.cancelAction)
                    if BugReport.relay == nil || state == .failed {
                        Button("Continue on GitHub") {
                            BugReport.openOnGitHub(description: trimmed, context: context)
                            close()
                        }
                        .keyboardShortcut(.defaultAction)
                        .disabled(trimmed.isEmpty)
                    } else {
                        Button("Send") { Task { await send() } }
                            .keyboardShortcut(.defaultAction)
                            .disabled(trimmed.isEmpty || state == .sending)
                    }
                }
            }
        }
        .padding(18)
        .frame(width: 440, height: 300)
    }

    private var trimmed: String { description.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func send() async {
        state = .sending
        do {
            state = .sent(try await BugReport.send(description: trimmed, context: context))
        } catch {
            state = .failed
        }
    }

    private func close() {
        description = ""
        state = .editing
        dismissWindow()
    }
}
