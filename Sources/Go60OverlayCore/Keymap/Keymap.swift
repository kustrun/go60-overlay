/// What one key does on one layer, ready to display and to match against key events.
public struct KeyBinding: Hashable, Sendable {
    public enum Role: Hashable, Sendable {
        case regular
        /// Activates a layer (hold, toggle, tap-dance, …).
        case layer(String)
        /// `&trans`: falls through to the layer below.
        case transparent
        /// `&none`: does nothing.
        case none
    }

    /// The original ZMK binding, e.g. `&mt RALT RET`.
    public var raw: String
    /// Main legend, e.g. `⏎`, `SymbolNav`, `⇧⌘Z`.
    public var label: String
    /// Small secondary legend, e.g. `hold ⌥` or `hold · 2× lock`.
    public var detail: String?
    public var role: Role
    /// The key sent on a normal tap (used to relabel keys for the active macOS input source).
    public var tap: KeyAction?
    /// Every key press the computer may see from this key (tap and hold), used to recognise it.
    public var outputs: [KeyAction]

    public init(raw: String, label: String, detail: String? = nil, role: Role = .regular,
                tap: KeyAction? = nil, outputs: [KeyAction] = []) {
        self.raw = raw
        self.label = label
        self.detail = detail
        self.role = role
        self.tap = tap
        self.outputs = outputs
    }

    public var isTransparent: Bool { role == .transparent }
    public var isNone: Bool { role == .none }
    public var layerName: String? { if case .layer(let name) = role { name } else { nil } }
    public var isLayerKey: Bool { layerName != nil }
    /// What Shift + key types (shown small above the legend on the base layer).
    public var shiftedLabel: String? { tap?.shiftedLabel }
}

public struct Layer: Hashable, Sendable {
    public let name: String
    public let bindings: [KeyBinding]

    public init(name: String, bindings: [KeyBinding]) {
        self.name = name
        self.bindings = bindings
    }
}

/// Keyboard models with a known physical layout.
public enum KeyboardModel: Hashable, Sendable {
    case go60
    case glove80
    case generic(keyCount: Int)

    public var displayName: String {
        switch self {
        case .go60: "Go60"
        case .glove80: "Glove80"
        case .generic(let count): "\(count)-key keyboard"
        }
    }
}

public struct Keymap: Hashable, Sendable {
    public let layers: [Layer]
    public let model: KeyboardModel

    public init(layers: [Layer], model: KeyboardModel) {
        self.layers = layers
        self.model = model
    }

    public var keyCount: Int { layers.first?.bindings.count ?? 0 }

    public func layerIndex(named name: String) -> Int? { layers.firstIndex { $0.name == name } }

    /// The binding in effect at `position` when `layer` is active on top of the base layer
    /// (`&trans` falls through to the base layer).
    public func effectiveBinding(layer: Int, position: Int) -> KeyBinding? {
        guard let own = layers[safe: layer]?.bindings[safe: position] else { return nil }
        return own.isTransparent ? layers[0].bindings[safe: position] : own
    }

    /// Layer keys on the base layer, in key order (each layer once), e.g. Magic, Keypad, SymbolNav.
    public var baseLayerKeys: [(layer: String, position: Int)] {
        guard let base = layers.first else { return [] }
        var seen = Set<String>()
        var result: [(layer: String, position: Int)] = []
        for (position, binding) in base.bindings.enumerated() {
            guard let name = binding.layerName, name != base.name, seen.insert(name).inserted else { continue }
            result.append((name, position))
        }
        return result
    }
}
