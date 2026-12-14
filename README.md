# Go60 Overlay

A macOS menu-bar app that shows your ZMK keymap on screen: a see-through picture of your keyboard
with the layer you're on. Made for the MoErgo **Go60**; it also draws the **Glove80** and shows any
other ZMK keymap as a simple grid.

> Unofficial. Not affiliated with or endorsed by MoErgo.

<img src="docs/demo.gif" width="1000" alt="Go60 Overlay demo: typing on the Base, Keypad and SymbolNav layers, then holding Magic">

## Features

- **Load any ZMK `.keymap`**, e.g. one downloaded from the MoErgo Layout Editor. It understands ZMK's
  built-in behaviors and custom ones defined in the file: hold-taps (home-row mods), tap-dances,
  mod-morphs, macros, sticky keys, and MoErgo's Magic key.
- **Overlay with keyboard focus**: double-tap **Option** (or use the menu-bar icon). Press keys to test
  them: the overlay lights the key, switches to the layer it came from and shows what it types.
  Nothing reaches other apps. Double-tap Option again to close; focus returns where you were.
- **Layer peek**: hold a layer key on its own and that layer pops up; press another key and it stays
  hidden. This needs a small addition to your keyboard firmware (below).
- Key legends follow your active macOS input source (e.g. German or Slovenian layouts).
- **Report a Bug…**: write one sentence, press Send. Technical details (versions, keyboard model,
  settings; never your keymap or what you type) are attached and shown before sending. Reports go
  through an anonymous relay ([relay/](relay/README.md)), so no GitHub account is needed.

## Install

Requires macOS 14 or later and Xcode 16 (Swift 6).

```sh
scripts/build-app.sh --install   # builds "Go60 Overlay.app" into /Applications
```

Then open it, choose **Load Keymap…** from the menu-bar icon and pick your `.keymap` file.

### Permissions

Double-tap Option and hiding the layer pop-up while you type need **Accessibility** permission
(System Settings → Privacy & Security → Accessibility). The app only checks *that* a key was pressed
and whether it was Option; it never stores, logs or sends what you type. Everything else works without it.

Ad-hoc signed builds look like a new app to macOS after every rebuild, so the permission has to be
granted again. Sign with your own identity to avoid that: `SIGN_IDENTITY="Your Identity" scripts/build-app.sh`.

## Layer pop-ups (firmware)

ZMK keyboards don't tell the computer which layer is active. A short addition to your layout in the
MoErgo Layout Editor makes the layer keys send hidden keys (F16–F19) that the app catches.
**Step-by-step guide with screenshots: [docs/SETUP.md](docs/SETUP.md).** The code itself is in
[`firmware/peek-behaviors.dtsi`](firmware/peek-behaviors.dtsi).

## Development

```sh
swift build      # debug build
swift test       # unit tests (parser, layouts, input logic)
```

- `Sources/Go60OverlayCore`: platform-independent logic (keymap parsing, physical layouts, key
  matching, layer-peek and double-tap state machines). Fully unit-tested.
- `Sources/Go60Overlay`: the SwiftUI/AppKit app (menu bar, overlay panel, Carbon hot keys, setup wizard).
- Debug builds can render offscreen (no screen capture), for docs and visual checks:
  `Go60Overlay --snapshot my.keymap out.png [layer]` and `Go60Overlay --demo my.keymap demo.gif`
  (binary at `$(swift build --show-bin-path)/Go60Overlay`).

Build settings: `BUNDLE_ID`, `VERSION` and `SIGN_IDENTITY` environment variables for
`scripts/build-app.sh`. Put your own `AppIcon.icns` / `MenuIcon.png` in `branding/` (ignored by git)
to override the default icons; `scripts/make-icon.swift` draws the default one.

## License

MIT, see [LICENSE](LICENSE).
