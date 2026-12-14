/// Works out which key (layer + position) on the keyboard most likely produced a key event.
///
/// The keyboard never tells the computer which layer is active, so this matches the event's key code
/// and modifiers against every binding. Modifiers the keyboard added itself (e.g. Shift for `LS(N9)`)
/// arrive together with the key, while modifiers the user holds arrive earlier; callers pass the former
/// as `impliedModifiers` so `(` from a symbol layer isn't mistaken for Shift + 9 on the base layer.
public struct KeyEventResolver: Sendable {
    public struct Match: Hashable, Sendable {
        public let layer: Int
        public let position: Int
        public let binding: KeyBinding
    }

    public let keymap: Keymap

    public init(keymap: Keymap) { self.keymap = keymap }

    public func resolve(macKeyCode: UInt16, modifiers: Set<Modifier>, impliedModifiers: Set<Modifier>,
                        preferredLayer: Int = 0) -> Match? {
        var best: (match: Match, score: Int)?
        for (layerIndex, layer) in keymap.layers.enumerated() {
            for (position, binding) in layer.bindings.enumerated() {
                for output in binding.outputs where output.macKeyCode == macKeyCode
                    && output.modifiers.isSubset(of: modifiers) {
                    var score = output.modifiers == impliedModifiers ? 100 : 0
                    if layerIndex == preferredLayer { score += 10 }
                    if layerIndex == 0 { score += 5 }
                    score -= layerIndex
                    if best == nil || score > best!.score {
                        best = (Match(layer: layerIndex, position: position, binding: binding), score)
                    }
                }
            }
        }
        return best?.match
    }
}
