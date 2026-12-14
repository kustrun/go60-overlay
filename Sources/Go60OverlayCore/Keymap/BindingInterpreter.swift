import Foundation

/// Turns ZMK binding tokens (`&mt RALT RET`, `&td_symnav_peek`, `&hrm LGUI A`) into display-ready
/// `KeyBinding`s. Knows ZMK's built-in behaviors and follows custom behaviors defined in the keymap
/// (hold-taps, tap-dances, mod-morphs, macros, sticky keys), including MoErgo's `&magic`.
struct BindingInterpreter: Sendable {
    struct Behavior: Sendable {
        var compatible: String
        /// Contents of each `<…>` group of the behavior's `bindings` property.
        var bindings: [[String]]
        var displayName: String?
    }

    var behaviors: [String: Behavior]
    var layerNames: [String]
    var defines: [String: String]

    private static let maxDepth = 8

    func interpret(_ tokens: [String], depth: Int = 0) -> KeyBinding {
        guard let behavior = tokens.first else { return KeyBinding(raw: "", label: "", role: .none) }
        let parameters = Array(tokens.dropFirst()).map(resolveDefine)
        let raw = ([behavior] + parameters).joined(separator: " ")
        func parameter(_ i: Int) -> String { parameters.indices.contains(i) ? parameters[i] : "" }

        if depth > Self.maxDepth { return KeyBinding(raw: raw, label: String(behavior.dropFirst())) }

        // Custom behaviors defined in the keymap take precedence (MoErgo defines `&magic` there).
        if let custom = behaviors[String(behavior.dropFirst())] {
            return interpretCustom(custom, name: behavior, parameters: parameters, raw: raw, depth: depth)
        }

        switch behavior {
        case "&kp":
            return keyBinding(raw: raw, action: KeyAction(expression: parameter(0)))
        case "&mt":
            let hold = KeyAction(expression: parameter(0)), tap = KeyAction(expression: parameter(1))
            return KeyBinding(raw: raw, label: tap.label, detail: "hold " + hold.label,
                           tap: tap, outputs: [tap, hold])
        case "&lt":
            let tap = KeyAction(expression: parameter(1)), layer = layerName(parameter(0))
            return KeyBinding(raw: raw, label: tap.label, detail: "hold " + layer, role: .layer(layer),
                           tap: tap, outputs: [tap])
        case "&mo":
            return layerBinding(raw: raw, layer: layerName(parameter(0)), detail: "hold")
        case "&to":
            return layerBinding(raw: raw, layer: layerName(parameter(0)), detail: "go to")
        case "&tog":
            return layerBinding(raw: raw, layer: layerName(parameter(0)), detail: "toggle")
        case "&sl":
            return layerBinding(raw: raw, layer: layerName(parameter(0)), detail: "one-shot")
        case "&sk":
            let action = KeyAction(expression: parameter(0))
            return KeyBinding(raw: raw, label: action.label, detail: "sticky", tap: action, outputs: [action])
        case "&kt":
            let action = KeyAction(expression: parameter(0))
            return KeyBinding(raw: raw, label: action.label, detail: "toggle", tap: action, outputs: [action])
        case "&trans":
            return KeyBinding(raw: raw, label: "▽", role: .transparent)
        case "&none":
            return KeyBinding(raw: raw, label: "", role: .none)
        case "&magic":  // MoErgo's Magic key, when its definition isn't part of the file
            return layerBinding(raw: raw, layer: layerName(parameter(0)), detail: "hold")
        case "&caps_word":
            return KeyBinding(raw: raw, label: "Caps Word")
        case "&key_repeat":
            return KeyBinding(raw: raw, label: "Repeat")
        case "&gresc":
            let escape = KeyAction(name: "ESC"), grave = KeyAction(name: "GRAVE")
            return KeyBinding(raw: raw, label: "Esc", detail: "⇧ `", tap: escape, outputs: [escape, grave])
        case "&bootloader":
            return KeyBinding(raw: raw, label: "Boot", detail: "flash")
        case "&sys_reset":
            return KeyBinding(raw: raw, label: "Reset")
        case "&soft_off":
            return KeyBinding(raw: raw, label: "Off")
        case "&studio_unlock":
            return KeyBinding(raw: raw, label: "Studio", detail: "unlock")
        case "&out":
            let labels = ["OUT_USB": "USB", "OUT_BLE": "BLE", "OUT_TOG": "USB⇄BLE"]
            return KeyBinding(raw: raw, label: labels[parameter(0)] ?? parameter(0), detail: "output")
        case "&bt":
            return KeyBinding(raw: raw, label: bluetoothLabel(parameter(0), parameter(1)))
        case "&rgb_ug":
            return KeyBinding(raw: raw, label: Self.rgbLabels[parameter(0)] ?? parameter(0), detail: "RGB")
        case "&ext_power":
            return KeyBinding(raw: raw, label: "Power", detail: parameter(0).replacingOccurrences(of: "EP_", with: ""))
        case "&mkp":
            return KeyBinding(raw: raw, label: Self.mouseButtonLabels[parameter(0)] ?? parameter(0), detail: "mouse")
        case "&mmv":
            return KeyBinding(raw: raw, label: Self.mouseMoveLabels[parameter(0)] ?? parameter(0), detail: "mouse")
        case "&msc":
            return KeyBinding(raw: raw, label: Self.mouseScrollLabels[parameter(0)] ?? parameter(0), detail: "scroll")
        default:
            if behavior.hasPrefix("&bt_"), let n = Int(behavior.dropFirst(4)) {  // MoErgo's BT profile keys
                return KeyBinding(raw: raw, label: "BT \(n + 1)", detail: "2× = off")
            }
            if let range = behavior.range(of: "LAYER_") {  // e.g. MoErgo's &td_LAYER_SymbolNav
                return layerBinding(raw: raw, layer: String(behavior[range.upperBound...]), detail: "hold · 2× lock")
            }
            return KeyBinding(raw: raw, label: Self.prettyName(behavior))
        }
    }

    // MARK: - Custom behaviors

    private func interpretCustom(_ custom: Behavior, name: String, parameters: [String], raw: String,
                                 depth: Int) -> KeyBinding {
        let groups = custom.bindings
        switch custom.compatible {
        case "zmk,behavior-hold-tap":
            guard groups.count >= 2 else { break }
            let hold = interpret(groups[0] + parameters.prefix(1), depth: depth + 1)
            let tap = interpret(groups[1] + parameters.dropFirst().prefix(1), depth: depth + 1)
            return combineHoldTap(hold: hold, tap: tap, raw: raw)

        case "zmk,behavior-tap-dance":
            let steps = groups.map { interpret($0, depth: depth + 1) }
            guard var first = steps.first else { break }
            first.raw = raw
            if let layer = first.layerName, steps.dropFirst().contains(where: { $0.layerName == layer }) {
                first.label = layer
                first.detail = "hold · 2× lock"
            } else if steps.count > 1 {
                first.detail = "2× " + steps[1].label
            }
            first.outputs = steps.flatMap(\.outputs)
            return first

        case "zmk,behavior-mod-morph":
            let variants = groups.map { interpret($0, depth: depth + 1) }
            guard var normal = variants.first else { break }
            normal.raw = raw
            if variants.count > 1 { normal.detail = "⇧ " + variants[1].label }
            normal.outputs = variants.flatMap(\.outputs)
            return normal

        case "zmk,behavior-sticky-key":
            guard let group = groups.first else { break }
            var inner = interpret(group + parameters.prefix(1), depth: depth + 1)
            inner.raw = raw
            inner.detail = "sticky"
            return inner

        case let compatible where compatible.hasPrefix("zmk,behavior-macro"):
            return interpretMacro(custom, name: name, raw: raw, depth: depth)

        case "zmk,behavior-caps-word":
            return KeyBinding(raw: raw, label: "Caps Word")
        case "zmk,behavior-key-repeat":
            return KeyBinding(raw: raw, label: "Repeat")
        default:
            break
        }
        return KeyBinding(raw: raw, label: custom.displayName.map(Self.prettyName) ?? Self.prettyName(name))
    }

    private func combineHoldTap(hold: KeyBinding, tap: KeyBinding, raw: String) -> KeyBinding {
        let outputs = tap.outputs + hold.outputs
        if let layer = hold.layerName {
            if tap.tap != nil {  // layer-tap: tap a key, hold for a layer
                return KeyBinding(raw: raw, label: tap.label, detail: "hold " + layer, role: .layer(layer),
                               tap: tap.tap, outputs: outputs)
            }
            // e.g. MoErgo Magic: hold for the layer, tap for a system action
            let detail = tap.label.isEmpty ? "hold" : "hold · tap " + tap.label
            return KeyBinding(raw: raw, label: layer, detail: detail, role: .layer(layer), outputs: outputs)
        }
        // mod-tap / home-row mod
        let detail = hold.label.isEmpty ? nil : "hold " + hold.label
        return KeyBinding(raw: raw, label: tap.label, detail: detail, role: tap.role == .none ? .regular : tap.role,
                       tap: tap.tap, outputs: outputs)
    }

    private static let macroControls: Set<String> = [
        "&macro_tap", "&macro_press", "&macro_release", "&macro_pause_for_release",
        "&macro_wait_time", "&macro_tap_time", "&macro_param_1to1", "&macro_param_1to2",
        "&macro_param_2to1", "&macro_param_2to2",
    ]

    private func interpretMacro(_ macro: Behavior, name: String, raw: String, depth: Int) -> KeyBinding {
        // Flatten all groups into one token stream and cut it into the bindings it runs.
        var steps: [[String]] = []
        for token in macro.bindings.flatMap({ $0 }) {
            if token.hasPrefix("&") {
                if Self.macroControls.contains(token) {
                    steps.append([])  // separator; numeric arguments of controls are dropped below
                } else {
                    steps.append([token])
                }
            } else if var last = steps.popLast() {
                if !last.isEmpty { last.append(token) }
                steps.append(last)
            }
        }
        let inner = steps.filter { !$0.isEmpty }.map { interpret($0, depth: depth + 1) }
        let outputs = inner.flatMap(\.outputs)
        if let layer = inner.compactMap(\.layerName).first {  // e.g. a "peek" macro wrapping &mo
            return KeyBinding(raw: raw, label: layer, detail: "hold", role: .layer(layer), outputs: outputs)
        }
        // One action, or setup steps followed by an action (MoErgo: `&out OUT_BLE` then `&bt BT_SEL 0`).
        let actions = inner.filter { $0.tap == nil }
        if var main = Set(inner.map(\.raw)).count == 1 ? inner.first : actions.last {
            main.raw = raw
            main.outputs = outputs
            return main
        }
        return KeyBinding(raw: raw, label: macro.displayName.map(Self.prettyName) ?? Self.prettyName(name),
                       detail: "macro", outputs: outputs)
    }

    // MARK: - Helpers

    private func keyBinding(raw: String, action: KeyAction) -> KeyBinding {
        KeyBinding(raw: raw, label: action.label, tap: action, outputs: [action])
    }

    private func layerBinding(raw: String, layer: String, detail: String) -> KeyBinding {
        KeyBinding(raw: raw, label: layer, detail: detail, role: .layer(layer))
    }

    private func resolveDefine(_ token: String) -> String {
        var token = token
        for _ in 0..<4 {
            guard let value = defines[token], value != token else { break }
            token = value
        }
        return token
    }

    /// `2`, `LAYER_Magic` (via `#define`) or a layer name → the layer's name.
    func layerName(_ reference: String) -> String {
        let resolved = resolveDefine(reference)
        if let index = Int(resolved), layerNames.indices.contains(index) { return layerNames[index] }
        if layerNames.contains(resolved) { return resolved }
        if resolved.hasPrefix("LAYER_") { return String(resolved.dropFirst("LAYER_".count)) }
        return resolved
    }

    private func bluetoothLabel(_ command: String, _ argument: String) -> String {
        let profile = (Int(argument) ?? 0) + 1
        switch command {
        case "BT_CLR": return "BT clear"
        case "BT_CLR_ALL": return "BT clear all"
        case "BT_SEL": return "BT \(profile)"
        case "BT_DISC": return "BT \(profile) off"
        case "BT_NXT": return "BT next"
        case "BT_PRV": return "BT prev"
        default: return command
        }
    }

    private static let rgbLabels = [
        "RGB_TOG": "Light", "RGB_ON": "Light on", "RGB_OFF": "Light off", "RGB_BRI": "Bri+", "RGB_BRD": "Bri−",
        "RGB_HUI": "Hue+", "RGB_HUD": "Hue−", "RGB_SAI": "Sat+", "RGB_SAD": "Sat−", "RGB_SPI": "Spd+",
        "RGB_SPD": "Spd−", "RGB_EFF": "Effect", "RGB_EFR": "Effect−", "RGB_STATUS": "Status",
    ]
    private static let mouseButtonLabels = [
        "LCLK": "Click", "RCLK": "Right click", "MCLK": "Middle click", "MB1": "Click", "MB2": "Right click",
        "MB3": "Middle click", "MB4": "Back", "MB5": "Forward",
    ]
    private static let mouseMoveLabels = ["MOVE_UP": "↑", "MOVE_DOWN": "↓", "MOVE_LEFT": "←", "MOVE_RIGHT": "→"]
    private static let mouseScrollLabels = [
        "SCRL_UP": "Scroll ↑", "SCRL_DOWN": "Scroll ↓", "SCRL_LEFT": "Scroll ←", "SCRL_RIGHT": "Scroll →",
    ]

    /// `&rgb_ug_status_macro` → `rgb ug status macro`, `"MAGIC_HOLD_TAP"` → `Magic Hold Tap`.
    static func prettyName(_ name: String) -> String {
        let stripped = name.trimmingCharacters(in: CharacterSet(charactersIn: "&\" "))
        let words = stripped.replacingOccurrences(of: "_", with: " ")
        return stripped == stripped.uppercased() ? words.capitalized : words
    }
}
