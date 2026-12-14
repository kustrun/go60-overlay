import Foundation
import Testing
@testable import Go60OverlayCore

@Suite struct KeymapParserTests {
    let go60 = try! KeymapParser.parse(Fixtures.go60)

    @Test func readsLayersAndModel() {
        #expect(go60.layers.map(\.name) == ["Base", "Keypad", "SymbolNav", "Magic"])
        #expect(go60.model == .go60)
        #expect(go60.layers.allSatisfy { $0.bindings.count == 60 })
    }

    @Test func labelsMoErgoBehaviors() {
        let base = go60.layers[0].bindings
        #expect(base[36].label == "Magic")
        #expect(base[36].detail == "hold · tap Status")
        #expect(base[47].label == "Keypad")
        #expect(base[47].detail == "hold · 2× lock")
        #expect(base[59].label == "⏎")
        #expect(base[59].detail == "hold ⌥")
        #expect(base[1].shiftedLabel == "!")
    }

    @Test func labelsPeekFirmwareBehaviors() {
        let symbolNav = go60.layers[0].bindings[54]
        #expect(symbolNav.layerName == "SymbolNav")
        #expect(symbolNav.detail == "hold · 2× lock")
        let magic = go60.layers[1].bindings[36]
        #expect(magic.layerName == "Magic")
        #expect(magic.detail == "2× Status")
        #expect(magic.outputs.contains(KeyAction(name: "F17")))
    }

    @Test func resolvesTransparentKeys() {
        #expect(go60.effectiveBinding(layer: 1, position: 1)?.label == "1")
        #expect(go60.baseLayerKeys.map(\.layer) == ["Magic", "Keypad", "SymbolNav"])
    }

    @Test func readsCustomBehaviorsOnGlove80() throws {
        let keymap = try KeymapParser.parse(Fixtures.glove80)
        #expect(keymap.model == .glove80)
        #expect(keymap.layers.map(\.name) == ["Typing", "nav"])
        let keys = keymap.layers[0].bindings
        #expect(keys[0].label == "A" && keys[0].detail == "hold ⌘")
        #expect(keys[1].label == "," && keys[1].detail == "⇧ ;")
        #expect(keys[2].label == "hello" && keys[2].detail == "macro")
        #expect(keys[3].label == "Space" && keys[3].layerName == "nav")
    }

    @Test func readsHandWrittenKeymaps() throws {
        let keymap = try KeymapParser.parse(Fixtures.generic)
        #expect(keymap.layers.map(\.name) == ["default"])
        #expect(keymap.layers[0].bindings.map(\.label) == ["Q", "W", "⇧", "⇧⌘Z"])
        #expect(keymap.layers[0].bindings[2].detail == "sticky")
        #expect(keymap.model == .generic(keyCount: 4))
    }

    @Test func rejectsFilesWithoutKeymap() {
        #expect(throws: KeymapParserError.noKeymapNode) { try KeymapParser.parse("/ { behaviors { }; };") }
    }

    @Test func layoutsMatchKeyCounts() {
        #expect(PhysicalLayout.go60.keys.count == 60)
        #expect(PhysicalLayout.glove80.keys.count == 80)
        #expect(PhysicalLayout.layout(for: .generic(keyCount: 42), keyCount: 42).keys.count == 42)
    }

    @Test func firmwareFileMatchesSnippet() throws {
        let file = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "../../firmware/peek-behaviors.dtsi").standardized
        #expect(try String(contentsOf: file, encoding: .utf8) == FirmwareSnippet.peekBehaviors)
    }
}
