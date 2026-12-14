#if DEBUG
import AppKit
import Go60OverlayCore
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Debug builds only: `Go60Overlay --demo <file.keymap> <out.gif>` renders a scripted, animated demo
/// of the overlay offscreen. Nothing on the real screen is captured.
@MainActor
enum Demo {
    private struct Frame {
        let image: CGImage
        let seconds: Double
    }

    static func runIfRequested() {
        let arguments = CommandLine.arguments
        guard let flag = arguments.firstIndex(of: "--demo"), arguments.count > flag + 2 else { return }
        do {
            let keymap = try KeymapParser.parse(String(contentsOfFile: arguments[flag + 1], encoding: .utf8))
            try writeGIF(frames(keymap), to: URL(filePath: arguments[flag + 2]))
            exit(0)
        } catch {
            FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
            exit(1)
        }
    }

    private static func frames(_ keymap: Keymap) -> [Frame] {
        let controller = AppController(keyLabels: KeyLabels(followsInputSource: false))
        controller.demoLoad(keymap)
        var frames: [Frame] = []
        var time = 100.0

        func capture(_ seconds: Double) {
            let view = OverlayView(controller: controller)
                .frame(width: 1000, height: 640, alignment: .top)  // same size for every frame
                .padding(.top, 30)
                .background(Color(red: 0.16, green: 0.18, blue: 0.21))
                .environment(\.colorScheme, .dark)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2  // retina-sharp; README shows it at half size
            if let image = renderer.cgImage { frames.append(Frame(image: image, seconds: seconds)) }
        }

        /// Presses and releases a key, as the keyboard would send it.
        func key(_ code: UInt16, _ characters: String, modifiers: Set<Modifier> = []) {
            time += 1
            controller.demoInput(InputEvent(kind: .keyDown, keyCode: code, modifiers: modifiers,
                                            characters: characters, timestamp: time))
            capture(0.35)
            controller.demoInput(InputEvent(kind: .keyUp, keyCode: code, modifiers: modifiers, timestamp: time + 0.1))
            capture(0.12)
        }

        // Walk the layers in tab order: Base → Keypad → SymbolNav → Magic.
        capture(1.2)
        for (code, character) in [(4, "h"), (34, "i"), (49, " ")] { key(UInt16(code), character) }
        capture(0.6)
        for (code, character) in [(89, "7"), (91, "8"), (92, "9")] { key(UInt16(code), character) }  // Keypad
        capture(0.8)
        key(25, "(", modifiers: [.shift])  // SymbolNav + Y
        key(29, ")", modifiers: [.shift])  // SymbolNav + U
        capture(1.2)
        controller.demoPeek("Magic")  // a layer key held on its own
        capture(2.0)
        controller.demoPeek(nil)
        capture(1.0)
        return frames
    }

    private static func writeGIF(_ frames: [Frame], to url: URL) throws {
        guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.gif.identifier as CFString,
                                                                frames.count, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationSetProperties(destination, [
            kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0],
        ] as CFDictionary)
        for frame in frames {
            CGImageDestinationAddImage(destination, frame.image, [
                kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: frame.seconds],
            ] as CFDictionary)
        }
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }
}
#endif
