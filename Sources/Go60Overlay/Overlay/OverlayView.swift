import Go60OverlayCore
import SwiftUI

struct OverlayView: View {
    @Bindable var controller: AppController

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if let keymap = controller.keymap {
                KeyboardView(keymap: keymap,
                             layer: min(controller.displayedLayer, keymap.layers.count - 1),
                             pressed: controller.session.pressedPositions,
                             highlighted: controller.setup?.phase == .done ? nil : controller.setup?.current?.position,
                             labels: controller.keyLabels)
            } else {
                Text("No keymap loaded. Use the menu bar icon → Load Keymap…")
                    .frame(width: 600, height: 200)
            }
            if let status = controller.status {
                Text(status).font(.caption).foregroundStyle(.orange)
            }
            if case .peek = controller.mode {
                EmptyView()
            } else if let setup = controller.setup {
                SetupPanel(wizard: setup, controller: controller)
            } else {
                TestArea(session: controller.session)
            }
        }
        .padding(18)
        .foregroundStyle(.white)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.black.opacity(0.78)))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(.white.opacity(0.15)))
        .fixedSize()
    }

    private var header: some View {
        HStack(spacing: 8) {
            ForEach(Array((controller.keymap?.layers ?? []).enumerated()), id: \.offset) { index, layer in
                Button(layer.name) { controller.displayedLayer = index }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(index == controller.displayedLayer ? Color.accentColor : .white.opacity(0.1)))
            }
            Spacer()
            Text(hint).font(.caption).opacity(0.6)
            if controller.mode == .interactive {
                Button("Close", systemImage: "xmark.circle.fill") { controller.hideOverlay() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .font(.title3)
                    .opacity(0.7)
            }
        }
    }

    private var hint: String {
        switch controller.mode {
        case .peek(let layer): "Holding \(layer)"
        case _ where controller.setup != nil: "Setup: layer keys"
        default: "Double-tap ⌥ to close · keys typed here go nowhere else"
        }
    }
}

/// Shows what the tested keys typed and which key produced them.
private struct TestArea: View {
    let session: TypingSession

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            panel("Typed (test area)") {
                Text(session.typedText.isEmpty ? "Type on your keyboard to test keys…" : session.typedText + "▏")
                    .font(.system(size: 14, design: .monospaced))
                    .opacity(session.typedText.isEmpty ? 0.4 : 1)
                    .lineLimit(5)
                    .truncationMode(.head)
            }
            panel("Last keys") {
                ForEach(Array(session.log.enumerated()), id: \.offset) { index, line in
                    Text(line).font(.system(size: 12, design: .monospaced)).lineLimit(1).opacity(index == 0 ? 1 : 0.6)
                }
            }
            .frame(width: 300)
        }
    }
}

private struct SetupPanel: View {
    let wizard: SetupWizard
    let controller: AppController

    var body: some View {
        panel(title) {
            Text(message).fixedSize(horizontal: false, vertical: true)
            if let note = wizard.note { Text(note).font(.callout).foregroundStyle(.orange) }
            HStack(spacing: 10) {
                switch wizard.phase {
                case .waitingForPress, .waitingForRelease:
                    action("Skip this key", wizard.skip)
                    action("Cancel setup", controller.hideOverlay)
                case .noSignal:
                    action("Try again", prominent: true, wizard.retry)
                    action("Copy firmware code", controller.copyFirmwareSnippet)
                    action("Skip this key", wizard.skip)
                case .done:
                    action("Copy firmware code", controller.copyFirmwareSnippet)
                    action("Close", prominent: true, controller.hideOverlay)
                }
            }
        }
    }

    private var title: String {
        guard let layer = wizard.current?.layer else { return "Setup finished" }
        return "Step \(wizard.step + 1) of \(wizard.targets.count): \(layer) key"
    }

    private var message: String {
        let layer = wizard.current?.layer ?? ""
        return switch wizard.phase {
        case .waitingForPress: "Press and HOLD the \(layer) key on your keyboard (highlighted in yellow)."
        case .waitingForRelease: "Got it. Now let go of the key."
        case .noSignal: """
            Nothing arrived from the keyboard: this layer key doesn't send a signal yet. Add the firmware code \
            to your layout (MoErgo Layout Editor → Custom Defined Behaviors), flash the keyboard, then run \
            "Set Up Layer Keys…" again.
            """
        case .done: wizard.learnedSignals.isEmpty
            ? "No layer key sent a signal. Holding layer keys won't show the overlay until the firmware code is added."
            : "Learned: \(Set(wizard.learnedSignals.compactMap(\.layer)).sorted().joined(separator: ", "))."
        }
    }

    private func action(_ title: String, prominent: Bool = false, _ perform: @escaping () -> Void) -> some View {
        Button(title, action: perform)
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Capsule().fill(prominent ? Color.accentColor : .white.opacity(0.14)))
    }
}

/// A titled, rounded section of the overlay.
private func panel<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(title).font(.caption).opacity(0.6)
        content()
    }
    .padding(10)
    .frame(maxWidth: .infinity, minHeight: 160, maxHeight: 160, alignment: .topLeading)
    .background(.white.opacity(0.06))
    .clipShape(RoundedRectangle(cornerRadius: 10))  // never draw past the panel
}
