import Go60OverlayCore

/// Small hand-written keymaps in the shapes the parser must handle.
enum Fixtures {
    /// A Go60 keymap as exported by the MoErgo Layout Editor (trimmed), with the peek firmware code.
    static let go60: String = {
        let base = """
            &kp EQUAL &kp N1 &kp N2 &kp N3 &kp N4 &kp N5 &kp N6 &kp N7 &kp N8 &kp N9 &kp N0 &kp MINUS
            &kp TAB &kp Q &kp W &kp E &kp R &kp T &kp Y &kp U &kp I &kp O &kp P &kp BSLH
            &kp ESC &kp A &kp S &kp D &kp F &kp G &kp H &kp J &kp K &kp L &kp SEMI &kp SQT
            &magic LAYER_Magic 0 &kp Z &kp X &kp C &kp V &kp B &kp N &kp M &kp COMMA &kp DOT &kp FSLH &td_LAYER_Keypad
            &kp GRAVE &kp DEL &kp BSPC &kp LCTRL &kp LBKT &kp RBKT
            &td_symnav_peek &kp LSHFT &kp LALT &kp LGUI &kp SPACE &mt RALT RET
            """
        let keypad = Array(repeating: "&trans", count: 18).joined(separator: " ")
            + " &kp KP_N7 &kp KP_N8 " + Array(repeating: "&trans", count: 16).joined(separator: " ")
            + " &magic_peek &kp LG(Z) " + Array(repeating: "&trans", count: 22).joined(separator: " ")
        let symbols = Array(repeating: "&trans", count: 18).joined(separator: " ")
            + " &kp LS(N9) &kp RPAR " + Array(repeating: "&none", count: 40).joined(separator: " ")
        let magic = "&bt BT_CLR " + Array(repeating: "&none", count: 37).joined(separator: " ")
            + " &bt_0 &bt_1 " + Array(repeating: "&none", count: 20).joined(separator: " ")
        return """
            #include <behaviors.dtsi>
            #define KB_TYPE_GO_60    2
            #define KB_TYPE          KB_TYPE_GO_60
            #define LAYER_Base 0
            #define LAYER_Keypad 1
            #define LAYER_SymbolNav 2
            #define LAYER_Magic 3
            / {
                macros {
                    rgb_ug_status_macro: rgb_ug_status_macro {
                        compatible = "zmk,behavior-macro";
                        #binding-cells = <0>;
                        bindings = <&rgb_ug RGB_STATUS>;
                    };
                };
                behaviors {
                    magic: magic {
                        compatible = "zmk,behavior-hold-tap";
                        label = "MAGIC_HOLD_TAP";
                        #binding-cells = <2>;
                        bindings = <&mo>, <&rgb_ug_status_macro>;
                    };
                };
            };
            / {
            \(FirmwareSnippet.peekBehaviors)
            };
            / {
                behaviors {
                    ZMK_TD_LAYER(td_LAYER_Keypad, 1)
                };
            };
            / {
                keymap {
                    compatible = "zmk,keymap";
                    layer_Base { bindings = < \(base) >; };
                    layer_Keypad { bindings = < \(keypad) >; };
                    layer_SymbolNav { bindings = < \(symbols) >; };
                    layer_Magic { bindings = < \(magic) >; };
                };
            };
            """
    }()

    /// A Glove80-sized keymap with home-row mods, a mod-morph and a macro.
    static let glove80: String = {
        var keys = Array(repeating: "&kp A", count: 80)
        keys[0] = "&hrm LGUI A"
        keys[1] = "&comma_morph"
        keys[2] = "&hello"
        keys[3] = "&lt 1 SPACE"
        return """
            / {
                behaviors {
                    hrm: home_row_mods {
                        compatible = "zmk,behavior-hold-tap";
                        #binding-cells = <2>;
                        flavor = "balanced";
                        bindings = <&kp>, <&kp>;
                    };
                    comma_morph: comma_morph {
                        compatible = "zmk,behavior-mod-morph";
                        #binding-cells = <0>;
                        bindings = <&kp COMMA>, <&kp SEMI>;
                        mods = <(MOD_LSFT|MOD_RSFT)>;
                    };
                };
                macros {
                    hello: hello {
                        compatible = "zmk,behavior-macro";
                        #binding-cells = <0>;
                        bindings = <&macro_tap &kp H &kp I>;
                    };
                };
                keymap {
                    compatible = "zmk,keymap";
                    base { display-name = "Typing"; bindings = < \(keys.joined(separator: " ")) >; };
                    nav { bindings = < \(Array(repeating: "&trans", count: 80).joined(separator: " ")) >; };
                };
            };
            """
    }()

    /// A small hand-written keymap for some other keyboard.
    static let generic = """
        /* comment with } brace */
        / {
            keymap {
                compatible = "zmk,keymap";
                default_layer {
                    // a line comment with &kp X
                    bindings = <
                        &kp Q &kp W &sk LSHFT &kp LG( LS(Z) )
                    >;
                };
            };
        };
        """
}
