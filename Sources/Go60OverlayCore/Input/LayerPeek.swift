/// A hidden key the keyboard sends to report a layer key (see `FirmwareSnippet`).
public struct PeekSignal: Hashable, Codable, Sendable {
    public var keyCode: UInt16
    /// Raw modifier flags that must accompany the key (usually 0).
    public var modifierFlags: UInt
    /// The layer whose key was pressed, or nil for "layer key released".
    public var layer: String?

    public init(keyCode: UInt16, modifierFlags: UInt = 0, layer: String?) {
        self.keyCode = keyCode
        self.modifierFlags = modifierFlags
        self.layer = layer
    }

    /// The signals `FirmwareSnippet.peekBehaviors` sends: F17/F18/F19 held, F16 released.
    public static let firmwareDefaults: [PeekSignal] = [
        PeekSignal(keyCode: 64, layer: "Magic"),
        PeekSignal(keyCode: 79, layer: "SymbolNav"),
        PeekSignal(keyCode: 80, layer: "Keypad"),
        PeekSignal(keyCode: 106, layer: nil),
    ]
}

/// Decides when to pop up a layer while its key is held.
///
/// Holding a layer key alone shows the layer after `delay`. Pressing any other key while holding
/// (or just before the signal arrives, which happens with tap-dance keys) means the layer is being
/// used, so the pop-up stays hidden until the layer key is released.
public struct LayerPeekStateMachine: Sendable {
    public enum Command: Equatable, Sendable {
        /// Call `delayElapsed(generation:)` after `seconds`.
        case schedule(seconds: Double, generation: Int)
        case show(layer: String)
        case hide
    }

    public var delay: Double
    public var recentKeyWindow = 0.35

    public private(set) var heldLayer: String?
    public private(set) var isShowing = false
    private var suppressed = false
    private var generation = 0
    private var lastOtherKeyAt = -Double.infinity

    public init(delay: Double = 0.6) { self.delay = delay }

    public mutating func layerPressed(_ layer: String, at time: Double) -> [Command] {
        heldLayer = layer
        if time - lastOtherKeyAt < recentKeyWindow { suppressed = true }
        if suppressed { return [] }
        if isShowing { return [.show(layer: layer)] }
        generation += 1
        return [.schedule(seconds: delay, generation: generation)]
    }

    public mutating func layerReleased() -> [Command] {
        heldLayer = nil
        suppressed = false
        generation += 1
        defer { isShowing = false }
        return isShowing ? [.hide] : []
    }

    public mutating func otherKeyPressed(at time: Double) -> [Command] {
        lastOtherKeyAt = time
        guard heldLayer != nil else { return [] }
        suppressed = true
        generation += 1
        defer { isShowing = false }
        return isShowing ? [.hide] : []
    }

    public mutating func delayElapsed(generation: Int) -> [Command] {
        guard generation == self.generation, let layer = heldLayer, !suppressed else { return [] }
        isShowing = true
        return [.show(layer: layer)]
    }

    /// Safety net when a release signal is lost.
    public mutating func reset() {
        heldLayer = nil
        suppressed = false
        isShowing = false
        generation += 1
    }
}
