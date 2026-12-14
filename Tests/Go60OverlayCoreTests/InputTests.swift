import Testing
@testable import Go60OverlayCore

@Suite struct KeyEventResolverTests {
    let resolver = KeyEventResolver(keymap: try! KeymapParser.parse(Fixtures.go60))

    private func match(_ keyCode: UInt16, _ modifiers: Set<Modifier>, implied: Set<Modifier>) -> String? {
        resolver.resolve(macKeyCode: keyCode, modifiers: modifiers, impliedModifiers: implied)
            .map { "\(resolver.keymap.layers[$0.layer].name) \($0.position)" }
    }

    @Test func prefersTheLayerThatAddsTheModifier() {
        #expect(match(25, [.shift], implied: [.shift]) == "SymbolNav 18")  // ( from SymbolNav + Y
        #expect(match(25, [.shift], implied: []) == "Base 9")              // Shift held + 9
    }

    @Test func findsKeysOnOtherLayers() {
        #expect(match(89, [], implied: []) == "Keypad 18")                 // keypad 7
        #expect(match(6, [.command], implied: [.command]) == "Keypad 37")  // ⌘Z
        #expect(match(6, [.command], implied: []) == "Base 37")            // Cmd held + Z
        #expect(match(36, [], implied: []) == "Base 59")                   // Enter thumb
    }
}

@Suite struct TypingSessionTests {
    @Test func tracksTypedTextAndLayer() throws {
        let keymap = try KeymapParser.parse(Fixtures.go60)
        var session = TypingSession()
        session.handle(InputEvent(kind: .keyDown, keyCode: 4, characters: "h", timestamp: 1), keymap: keymap)
        session.handle(InputEvent(kind: .keyDown, keyCode: 25, modifiers: [.shift], characters: "(", timestamp: 2),
                       keymap: keymap)
        #expect(session.typedText == "h(")
        #expect(session.displayedLayer == 2)
        #expect(session.log.first == "SymbolNav + Y  →  (")
        #expect(session.pressedPositions == [18, 30])
    }
}

@Suite struct DoubleTapDetectorTests {
    private func option(_ down: Bool, at time: Double) -> InputEvent {
        InputEvent(kind: .flagsChanged, keyCode: 58, modifiers: down ? [.option] : [],
                   rawFlags: down ? 0x20 : 0, timestamp: time)
    }

    @Test func detectsTwoQuickTaps() {
        var detector = DoubleTapDetector()
        let events = [option(true, at: 0), option(false, at: 0.1), option(true, at: 0.2), option(false, at: 0.3)]
        var results: [Bool] = []
        for event in events { results.append(detector.handle(event)) }
        #expect(results == [false, false, false, true])
    }

    @Test func ignoresTapsWithAKeyInBetween() {
        var detector = DoubleTapDetector()
        _ = detector.handle(option(true, at: 0))
        _ = detector.handle(option(false, at: 0.1))
        _ = detector.handle(InputEvent(kind: .keyDown, keyCode: 0, timestamp: 0.15))
        _ = detector.handle(option(true, at: 0.2))
        let result = detector.handle(option(false, at: 0.3))
        #expect(!result)
    }
}

@Suite struct LayerPeekTests {
    @Test func showsALayerHeldOnItsOwn() {
        var peek = LayerPeekStateMachine(delay: 0.6)
        let pressed = peek.layerPressed("Magic", at: 10)
        let elapsed = peek.delayElapsed(generation: 1)
        let released = peek.layerReleased()
        #expect(pressed == [.schedule(seconds: 0.6, generation: 1)])
        #expect(elapsed == [.show(layer: "Magic")])
        #expect(released == [.hide])
    }

    @Test func staysHiddenWhenTheLayerIsUsed() {
        var peek = LayerPeekStateMachine()
        _ = peek.layerPressed("SymbolNav", at: 10)
        let other = peek.otherKeyPressed(at: 10.1)
        let elapsed = peek.delayElapsed(generation: 1)
        #expect(other.isEmpty)
        #expect(elapsed.isEmpty)
    }

    @Test func hidesWhenAKeyIsPressedWhileShowing() {
        var peek = LayerPeekStateMachine()
        _ = peek.layerPressed("SymbolNav", at: 10)
        _ = peek.delayElapsed(generation: 1)
        let other = peek.otherKeyPressed(at: 11)
        #expect(other == [.hide])
    }

    @Test func treatsAKeyJustBeforeTheSignalAsUse() {
        var peek = LayerPeekStateMachine()
        _ = peek.otherKeyPressed(at: 9.9)  // tap-dance keys send their signal after the first key
        let pressed = peek.layerPressed("SymbolNav", at: 10)
        #expect(pressed.isEmpty)
    }
}
