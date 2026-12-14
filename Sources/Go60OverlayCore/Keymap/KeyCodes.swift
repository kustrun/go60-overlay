/// ZMK key names mapped to macOS virtual key codes (US ANSI positions) and display labels.
public enum KeyCodes {
    public struct Info: Sendable {
        /// macOS virtual key code, or `nil` for keys macOS doesn't deliver as key events (media keys).
        public let macKeyCode: UInt16?
        public let label: String
    }

    public static func info(_ name: String) -> Info? { table[name] }

    /// Label for a macOS virtual key code (prefers the main block over the keypad).
    public static func label(forMacKeyCode code: UInt16) -> String { labelsByMacKeyCode[code] ?? "key \(code)" }

    /// Resolves ZMK aliases (`ENTER` → `RET`, `NUMBER_1` → `N1`) and shifted names (`LPAR` → Shift + `N9`).
    public static func canonicalize(_ name: String) -> (name: String, addsShift: Bool) {
        let name = aliases[name] ?? name
        if let base = shiftedAliases[name] { return (base, true) }
        return (name, false)
    }

    /// What Shift + key types on a US layout (`N1` → `!`).
    public static func shiftedLabel(_ name: String) -> String? { shiftedLabels[name] }

    // MARK: - Tables

    private static let table: [String: Info] = {
        var t: [String: Info] = [:]
        let letters: [(String, UInt16)] = [
            ("A", 0), ("S", 1), ("D", 2), ("F", 3), ("H", 4), ("G", 5), ("Z", 6), ("X", 7), ("C", 8), ("V", 9),
            ("B", 11), ("Q", 12), ("W", 13), ("E", 14), ("R", 15), ("Y", 16), ("T", 17), ("O", 31), ("U", 32),
            ("I", 34), ("P", 35), ("L", 37), ("J", 38), ("K", 40), ("N", 45), ("M", 46),
        ]
        for (name, code) in letters { t[name] = Info(macKeyCode: code, label: name) }
        let digits: [UInt16] = [29, 18, 19, 20, 21, 23, 22, 26, 28, 25]
        for (i, code) in digits.enumerated() { t["N\(i)"] = Info(macKeyCode: code, label: "\(i)") }
        let keypad: [UInt16] = [82, 83, 84, 85, 86, 87, 88, 89, 91, 92]
        for (i, code) in keypad.enumerated() { t["KP_N\(i)"] = Info(macKeyCode: code, label: "\(i)") }
        let functionKeys: [UInt16] = [122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111,
                                      105, 107, 113, 106, 64, 79, 80, 90]
        for (i, code) in functionKeys.enumerated() { t["F\(i + 1)"] = Info(macKeyCode: code, label: "F\(i + 1)") }
        for n in 21...24 { t["F\(n)"] = Info(macKeyCode: nil, label: "F\(n)") }

        let other: [(String, UInt16?, String)] = [
            ("EQUAL", 24, "="), ("MINUS", 27, "-"), ("RBKT", 30, "]"), ("LBKT", 33, "["), ("SQT", 39, "'"),
            ("SEMI", 41, ";"), ("BSLH", 42, "\\"), ("NON_US_BSLH", 42, "\\"), ("COMMA", 43, ","),
            ("FSLH", 44, "/"), ("DOT", 47, "."), ("GRAVE", 50, "`"), ("NON_US_BACKSLASH", 10, "§"),
            ("RET", 36, "⏎"), ("TAB", 48, "⇥"), ("SPACE", 49, "Space"), ("BSPC", 51, "⌫"), ("ESC", 53, "Esc"),
            ("DEL", 117, "⌦"), ("HOME", 115, "Home"), ("END", 119, "End"), ("PG_UP", 116, "PgUp"),
            ("PG_DN", 121, "PgDn"), ("LEFT", 123, "←"), ("RIGHT", 124, "→"), ("DOWN", 125, "↓"), ("UP", 126, "↑"),
            ("INS", 114, "Ins"), ("CAPS", 57, "⇪"),
            ("LSHFT", 56, "⇧"), ("RSHFT", 60, "⇧"), ("LCTRL", 59, "Ctrl"), ("RCTRL", 62, "Ctrl"),
            ("LALT", 58, "⌥"), ("RALT", 61, "⌥"), ("LGUI", 55, "⌘"), ("RGUI", 54, "⌘"),
            ("KP_DOT", 65, "."), ("KP_MULTIPLY", 67, "*"), ("KP_PLUS", 69, "+"), ("KP_NUM", 71, "Num"),
            ("KP_SLASH", 75, "/"), ("KP_ENTER", 76, "⏎"), ("KP_MINUS", 78, "-"), ("KP_EQUAL", 81, "="),
            ("PSCRN", 105, "PrtSc"), ("SLCK", 107, "ScrLk"), ("PAUSE_BREAK", 113, "Pause"), ("K_APP", 110, "Menu"),
            ("K_MUTE", nil, "Mute"), ("K_VOL_UP", nil, "Vol+"), ("K_VOL_DN", nil, "Vol−"),
            ("C_VOL_UP", nil, "Vol+"), ("C_VOL_DN", nil, "Vol−"), ("C_MUTE", nil, "Mute"),
            ("C_PP", nil, "⏯"), ("C_PLAY", nil, "▶︎"), ("C_PAUSE", nil, "⏸"), ("C_STOP", nil, "⏹"),
            ("C_NEXT", nil, "⏭"), ("C_PREV", nil, "⏮"), ("C_FF", nil, "⏩"), ("C_RW", nil, "⏪"),
            ("C_BRI_UP", nil, "☀︎+"), ("C_BRI_DN", nil, "☀︎−"), ("C_EJECT", nil, "⏏"),
            ("C_AL_CALC", nil, "Calc"), ("C_AC_SEARCH", nil, "Search"),
        ]
        for (name, code, label) in other { t[name] = Info(macKeyCode: code, label: label) }
        return t
    }()

    private static let aliases: [String: String] = {
        var a: [String: String] = [
            "ENTER": "RET", "RETURN": "RET", "RETURN2": "RET", "BACKSPACE": "BSPC", "DELETE": "DEL",
            "ESCAPE": "ESC", "SPC": "SPACE", "LEFT_BRACKET": "LBKT", "RIGHT_BRACKET": "RBKT",
            "BACKSLASH": "BSLH", "SEMICOLON": "SEMI", "APOS": "SQT", "APOSTROPHE": "SQT", "SINGLE_QUOTE": "SQT",
            "PERIOD": "DOT", "SLASH": "FSLH", "LEFT_ARROW": "LEFT", "RIGHT_ARROW": "RIGHT", "UP_ARROW": "UP",
            "DOWN_ARROW": "DOWN", "PAGE_UP": "PG_UP", "PAGE_DOWN": "PG_DN", "INSERT": "INS", "CAPSLOCK": "CAPS",
            "CLCK": "CAPS", "LSHIFT": "LSHFT", "LEFT_SHIFT": "LSHFT", "RSHIFT": "RSHFT", "RIGHT_SHIFT": "RSHFT",
            "LCTL": "LCTRL", "LEFT_CONTROL": "LCTRL", "RCTL": "RCTRL", "RIGHT_CONTROL": "RCTRL",
            "LEFT_ALT": "LALT", "RIGHT_ALT": "RALT", "LCMD": "LGUI", "LWIN": "LGUI", "LMETA": "LGUI",
            "LEFT_GUI": "LGUI", "LEFT_COMMAND": "LGUI", "RCMD": "RGUI", "RWIN": "RGUI", "RMETA": "RGUI",
            "RIGHT_GUI": "RGUI", "RIGHT_COMMAND": "RGUI", "PRINTSCREEN": "PSCRN", "SCROLLLOCK": "SLCK",
            "K_APPLICATION": "K_APP", "K_CONTEXT_MENU": "K_APP", "KP_NUMLOCK": "KP_NUM", "KP_NLCK": "KP_NUM",
            "KP_ASTERISK": "KP_MULTIPLY", "KP_DIVIDE": "KP_SLASH", "KP_SUBTRACT": "KP_MINUS",
            "KP_DECIMAL": "KP_DOT", "KP_RETURN": "KP_ENTER", "GRAVE_ACCENT": "GRAVE", "EQUALS": "EQUAL",
            "C_VOLUME_UP": "C_VOL_UP", "C_VOLUME_DOWN": "C_VOL_DN", "C_PLAY_PAUSE": "C_PP",
            "C_NEXT_TRACK": "C_NEXT", "C_PREVIOUS": "C_PREV", "C_PREV_TRACK": "C_PREV",
            "C_BRIGHTNESS_INC": "C_BRI_UP", "C_BRIGHTNESS_DEC": "C_BRI_DN", "C_BRI_INC": "C_BRI_UP",
            "C_BRI_DEC": "C_BRI_DN",
        ]
        for i in 0...9 {
            a["NUMBER_\(i)"] = "N\(i)"
            a["NUM_\(i)"] = "N\(i)"
            a["KP_NUMBER_\(i)"] = "KP_N\(i)"
        }
        return a
    }()

    private static let shiftedAliases: [String: String] = [
        "EXCL": "N1", "EXCLAMATION": "N1", "AT": "N2", "AT_SIGN": "N2", "HASH": "N3", "POUND": "N3",
        "DLLR": "N4", "DOLLAR": "N4", "PRCNT": "N5", "PERCENT": "N5", "CARET": "N6", "AMPS": "N7",
        "AMPERSAND": "N7", "STAR": "N8", "ASTRK": "N8", "ASTERISK": "N8", "LPAR": "N9",
        "LEFT_PARENTHESIS": "N9", "RPAR": "N0", "RIGHT_PARENTHESIS": "N0", "UNDER": "MINUS",
        "UNDERSCORE": "MINUS", "PLUS": "EQUAL", "LBRC": "LBKT", "LEFT_BRACE": "LBKT", "RBRC": "RBKT",
        "RIGHT_BRACE": "RBKT", "PIPE": "BSLH", "COLON": "SEMI", "DQT": "SQT", "DOUBLE_QUOTES": "SQT",
        "TILDE": "GRAVE", "LT": "COMMA", "LESS_THAN": "COMMA", "GT": "DOT", "GREATER_THAN": "DOT",
        "QMARK": "FSLH", "QUESTION": "FSLH",
    ]

    private static let shiftedLabels: [String: String] = [
        "N1": "!", "N2": "@", "N3": "#", "N4": "$", "N5": "%", "N6": "^", "N7": "&", "N8": "*", "N9": "(",
        "N0": ")", "MINUS": "_", "EQUAL": "+", "LBKT": "{", "RBKT": "}", "BSLH": "|", "SEMI": ":",
        "SQT": "\"", "GRAVE": "~", "COMMA": "<", "DOT": ">", "FSLH": "?",
    ]

    private static let labelsByMacKeyCode: [UInt16: String] = {
        var result: [UInt16: String] = [:]
        for (name, info) in table.sorted(by: { $0.key < $1.key }) {
            guard let code = info.macKeyCode else { continue }
            if result[code] == nil || !name.hasPrefix("KP_") { result[code] = info.label }
        }
        return result
    }()
}
