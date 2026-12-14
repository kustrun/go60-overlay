import AppKit
import SwiftUI

/// A borderless, see-through, non-activating panel. It can take keyboard focus without deactivating
/// the app you were typing in, so focus returns there as soon as it closes.
final class OverlayPanel: NSPanel {
    init<Content: View>(content: Content) {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        isFloatingPanel = true
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = false
        isMovableByWindowBackground = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        contentView = NSHostingView(rootView: content)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Shows the panel at the bottom center of the screen with the mouse.
    func present(interactive: Bool) {
        if let hosting = contentView, let screen = NSScreen.main {
            let size = hosting.fittingSize
            let frame = screen.visibleFrame
            setFrame(NSRect(x: frame.midX - size.width / 2, y: frame.minY + 40, width: size.width, height: size.height),
                     display: true)
        }
        ignoresMouseEvents = !interactive
        orderFrontRegardless()
        guard interactive else { return }
        makeKey()
        if !isKeyWindow {  // macOS can refuse focus to a non-activating panel; activate as a fallback
            NSApp.activate()
            makeKey()
        }
    }
}
