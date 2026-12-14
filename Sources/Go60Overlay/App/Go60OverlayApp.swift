import AppKit
import Go60OverlayCore
import SwiftUI

@main
struct Go60OverlayApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(controller: appDelegate.controller)
        } label: {
            if let icon = NSImage(named: "MenuIcon") {
                Image(nsImage: icon)
            } else {
                Image(systemName: "keyboard")
            }
        }
        Window("Report a Bug", id: "report-bug") {
            BugReportView(context: appDelegate.controller.bugReportContext)
        }
        .windowResizability(.contentSize)
        Settings {
            SettingsView(preferences: appDelegate.controller.preferences)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    @MainActor let controller = AppController()

    func applicationWillFinishLaunching(_ notification: Notification) {
        #if DEBUG
        MainActor.assumeIsolated {
            Snapshot.runIfRequested()
            Demo.runIfRequested()
        }
        #endif
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated { controller.start() }
    }
}

private struct MenuContent: View {
    let controller: AppController
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(controller.mode == .interactive ? "Hide Overlay" : "Show Overlay", action: controller.toggleOverlay)
        Divider()
        Button("Load Keymap…", action: controller.chooseKeymap)
        Button("Set Up Layer Keys…", action: controller.startSetup)
            .disabled(controller.keymap == nil)
        Button("Copy Firmware Code", action: controller.copyFirmwareSnippet)
        if !controller.hasAccessibility {
            Divider()
            Button("Allow Accessibility (for double-tap ⌥)…") {
                NSWorkspace.shared.open(URL(string:
                    "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            }
        }
        Divider()
        Button("Report a Bug…") {
            NSApp.activate()
            openWindow(id: "report-bug")
        }
        Button("Settings…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")
        Button("Quit Go60 Overlay") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}

private struct SettingsView: View {
    @Bindable var preferences: Preferences

    var body: some View {
        Form {
            Toggle("Double-tap Option opens the overlay", isOn: $preferences.doubleTapOptionEnabled)
            LabeledContent("Show a held layer after") {
                Slider(value: $preferences.peekDelay, in: 0.2...1.5, step: 0.1) {
                    Text(preferences.peekDelay.formatted(.number.precision(.fractionLength(1))) + " s")
                }
            }
            LabeledContent("Learned layer keys") {
                Text(preferences.peekSignals.compactMap(\.layer).sorted().joined(separator: ", ").nilIfEmpty ?? "None")
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
