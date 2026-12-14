/// ZMK code for the MoErgo Layout Editor's "Custom Defined Behaviors" box. It makes the layer keys
/// send hidden keys (F16–F19) so the app can show a layer while its key is held.
///
/// Keep in sync with `firmware/peek-behaviors.dtsi` (a test checks this).
public enum FirmwareSnippet {
    public static let peekBehaviors = #"""
    /*
     * Go60 Overlay "peek" behaviors.
     * Paste this whole block into the Layout Editor's "Custom Defined Behaviors" box.
     * (The editor wraps that box in "/ { ... };" itself, so this file has no outer "/ {" block.)
     *
     * Each layer key does its normal job and also sends a hidden signal to the computer:
     *   F17 = Magic held, F18 = SymbolNav held, F19 = Keypad held, F16 = layer key released.
     * Magic: hold = Magic layer, double-tap = status lights (battery, Bluetooth, layers).
     * Go60 Overlay catches these keys system-wide (other apps never see them) and shows that layer.
     *
     * Then set these keys to "Custom Behavior":
     *   Magic key (every layer it appears on)  &magic_peek
     *   SymbolNav layer key                    &td_symnav_peek
     *   Keypad layer key                       &td_keypad_peek
     */
    macros {
        magic_peek_hold: magic_peek_hold {
            compatible = "zmk,behavior-macro";
            label = "MAGIC_PEEK_HOLD";
            #binding-cells = <0>;
            wait-ms = <0>;
            tap-ms = <10>;
            bindings
                = <&macro_tap &kp F17>
                , <&macro_press &mo LAYER_Magic>
                , <&macro_pause_for_release>
                , <&macro_release &mo LAYER_Magic>
                , <&macro_tap &kp F16>
                ;
        };
        symnav_peek: symnav_peek {
            compatible = "zmk,behavior-macro";
            label = "SYMNAV_PEEK";
            #binding-cells = <0>;
            wait-ms = <0>;
            tap-ms = <10>;
            bindings
                = <&macro_tap &kp F18>
                , <&macro_press &mo LAYER_SymbolNav>
                , <&macro_pause_for_release>
                , <&macro_release &mo LAYER_SymbolNav>
                , <&macro_tap &kp F16>
                ;
        };
        keypad_peek: keypad_peek {
            compatible = "zmk,behavior-macro";
            label = "KEYPAD_PEEK";
            #binding-cells = <0>;
            wait-ms = <0>;
            tap-ms = <10>;
            bindings
                = <&macro_tap &kp F19>
                , <&macro_press &mo LAYER_Keypad>
                , <&macro_pause_for_release>
                , <&macro_release &mo LAYER_Keypad>
                , <&macro_tap &kp F16>
                ;
        };
    };
    behaviors {
        /* Magic key: hold = Magic layer (with peek), double-tap = status lights. */
        magic_peek: magic_peek {
            compatible = "zmk,behavior-tap-dance";
            label = "MAGIC_PEEK";
            #binding-cells = <0>;
            tapping-term-ms = <200>;
            bindings = <&magic_peek_hold>, <&rgb_ug_status_macro>;
        };
        /* Like the default layer keys: hold = layer while held (with peek), double-tap = lock layer. */
        td_symnav_peek: td_symnav_peek {
            compatible = "zmk,behavior-tap-dance";
            label = "TD_SYMNAV_PEEK";
            #binding-cells = <0>;
            tapping-term-ms = <200>;
            bindings = <&symnav_peek>, <&to LAYER_SymbolNav>;
        };
        td_keypad_peek: td_keypad_peek {
            compatible = "zmk,behavior-tap-dance";
            label = "TD_KEYPAD_PEEK";
            #binding-cells = <0>;
            tapping-term-ms = <200>;
            bindings = <&keypad_peek>, <&to LAYER_Keypad>;
        };
    };

    """#
}
