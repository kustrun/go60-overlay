#if DEBUG
import AppKit
import Go60OverlayCore
import SwiftUI

/// Debug builds only: `Go60Overlay --snapshot <file.keymap> <out.png> [layer]` renders the overlay
/// to a PNG without a window (handy for screenshots and visual checks).
@MainActor
enum Snapshot {
    static func runIfRequested() {
        let arguments = CommandLine.arguments
        guard let flag = arguments.firstIndex(of: "--snapshot"), arguments.count > flag + 2 else { return }
        do {
            let keymap = try KeymapParser.parse(String(contentsOfFile: arguments[flag + 1], encoding: .utf8))
            let layer = arguments.count > flag + 3 ? Int(arguments[flag + 3]) ?? 0 : 0
            let view = KeyboardView(keymap: keymap, layer: layer, labels: KeyLabels(followsInputSource: false))
                .padding(18)
                .background(Color.black.opacity(0.78), in: RoundedRectangle(cornerRadius: 20))
                .foregroundStyle(.white)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            guard let image = renderer.cgImage else { exit(1) }
            try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?
                .write(to: URL(filePath: arguments[flag + 2]))
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
            exit(1)
        }
    }
}
#endif
