import Foundation

public enum KeymapParserError: Error, LocalizedError, Equatable {
    case noKeymapNode
    case noLayers

    public var errorDescription: String? {
        switch self {
        case .noKeymapNode: "No keymap node (compatible = \"zmk,keymap\") was found in this file."
        case .noLayers: "The keymap node contains no layers with bindings."
        }
    }
}

/// Reads a ZMK `.keymap` file, e.g. one downloaded from the MoErgo Layout Editor.
public enum KeymapParser {
    public static func parse(_ source: String) throws -> Keymap {
        let document = Devicetree.parse(source)
        let nodes = document.root.allNodes

        guard let keymapNode = nodes.first(where: { $0.stringProperty("compatible") == "zmk,keymap" })
            ?? nodes.first(where: { $0.name == "keymap" })
        else { throw KeymapParserError.noKeymapNode }

        let layerNodes = keymapNode.children.filter { $0.properties["bindings"] != nil }
        guard !layerNodes.isEmpty else { throw KeymapParserError.noLayers }

        let layerNames = layerNodes.map(layerName)
        let interpreter = BindingInterpreter(behaviors: behaviorDefinitions(in: nodes),
                                             layerNames: layerNames, defines: document.defines)
        let layers = zip(layerNodes, layerNames).map { node, name in
            let cells = Devicetree.cellGroups(node.properties["bindings"] ?? "").joined(separator: " ")
            return Layer(name: name, bindings: splitBindings(Devicetree.tokens(cells)).map { interpreter.interpret($0) })
        }
        return Keymap(layers: layers, model: model(defines: document.defines, keyCount: layers[0].bindings.count))
    }

    // MARK: - Private

    /// `layer_SymbolNav` → `SymbolNav`; a `display-name` property wins.
    private static func layerName(_ node: DevicetreeNode) -> String {
        if let display = node.stringProperty("display-name") ?? node.stringProperty("label"), !display.isEmpty {
            return display
        }
        var name = node.name
        if name.hasPrefix("layer_") { name.removeFirst("layer_".count) }
        if name.hasSuffix("_layer") { name.removeLast("_layer".count) }
        return name
    }

    /// `&kp A &mt LSHFT B` → `[["&kp", "A"], ["&mt", "LSHFT", "B"]]`.
    static func splitBindings(_ tokens: [String]) -> [[String]] {
        var bindings: [[String]] = []
        for token in tokens {
            if token.hasPrefix("&") || bindings.isEmpty {
                bindings.append([token])
            } else {
                bindings[bindings.count - 1].append(token)
            }
        }
        return bindings
    }

    private static func behaviorDefinitions(in nodes: [DevicetreeNode]) -> [String: BindingInterpreter.Behavior] {
        var behaviors: [String: BindingInterpreter.Behavior] = [:]
        for node in nodes {
            if let compatible = node.stringProperty("compatible"), compatible.hasPrefix("zmk,behavior-") {
                let groups = Devicetree.cellGroups(node.properties["bindings"] ?? "").map(Devicetree.tokens)
                let behavior = BindingInterpreter.Behavior(
                    compatible: compatible, bindings: groups,
                    displayName: node.stringProperty("display-name") ?? node.stringProperty("label"))
                behaviors[node.label ?? node.name] = behavior
            }
            for call in node.macroCalls {
                if let (name, behavior) = behaviorFromHelperMacro(call.name, call.arguments) {
                    behaviors[name] = behavior
                }
            }
        }
        return behaviors
    }

    /// Understands MoErgo's `ZMK_TD_LAYER(name, layer)` and zmk-helpers style
    /// `ZMK_HOLD_TAP(name, bindings = <&kp>, <&kp>; …)` declarations.
    private static func behaviorFromHelperMacro(_ macro: String, _ arguments: String)
        -> (String, BindingInterpreter.Behavior)? {
        let parts = arguments.split(separator: ",", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard let name = parts.first, !name.isEmpty else { return nil }
        if macro == "ZMK_TD_LAYER", parts.count == 2 {
            return (name, .init(compatible: "zmk,behavior-tap-dance",
                                bindings: [["&mo", parts[1]], ["&to", parts[1]]], displayName: nil))
        }
        let kinds = [("HOLD_TAP", "zmk,behavior-hold-tap"), ("TAP_DANCE", "zmk,behavior-tap-dance"),
                     ("MOD_MORPH", "zmk,behavior-mod-morph"), ("MACRO", "zmk,behavior-macro")]
        guard let kind = kinds.first(where: { macro.contains($0.0) }),
              let range = arguments.range(of: "bindings") else { return nil }
        let rest = arguments[range.upperBound...]
        let value = rest.split(separator: ";", maxSplits: 1).first.map(String.init) ?? ""
        let groups = Devicetree.cellGroups(value).map(Devicetree.tokens)
        return (name, .init(compatible: kind.1, bindings: groups, displayName: nil))
    }

    private static func model(defines: [String: String], keyCount: Int) -> KeyboardModel {
        switch defines["KB_TYPE"] {
        case "KB_TYPE_GO_60" where keyCount == 60: return .go60
        case "KB_TYPE_GLOVE_80" where keyCount == 80: return .glove80
        default: break
        }
        switch keyCount {
        case 60: return .go60
        case 80: return .glove80
        default: return .generic(keyCount: keyCount)
        }
    }
}
