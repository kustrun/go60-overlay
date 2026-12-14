# Set up layer pop-ups

Out of the box, your keyboard doesn't tell the Mac which layer key you're holding. These steps add a
small piece of code to your layout in the **MoErgo Layout Editor** so it does. It takes about five
minutes and you only do it once.

You need: your layout open in the [MoErgo Layout Editor](https://my.moergo.com) and Go60 Overlay running.

## 1. Paste the code

1. Click the Go60 Overlay menu-bar icon → **Copy Firmware Code**.
2. In the Layout Editor, scroll below the keyboard to **Custom Defined Behaviors**.
3. Click into that box and paste (**⌘V**). If the box already has code, put this below it.

## 2. Change three keys

These are the three green keys on the base layer (layer **0**):

![The Magic, SymbolNav and Keypad keys in the Layout Editor](images/1-keys-to-change.png)

For each key, **double-click** it and in the window that opens:

![Choosing Custom Behavior in the key editor](images/2-custom-behavior.png)

1. Type `custom` in the search box.
2. Choose **Custom Behavior**.
3. Type the value from the table into **Custom value**.
4. Click **Confirm**.

| Key | Custom value |
|---|---|
| ① Magic | `&magic_peek` |
| ② SymbolNav (left thumb) | `&td_symnav_peek` |
| ③ Keypad | `&td_keypad_peek` |

The Magic key also sits on layers **1** and **2** (circles on the left of the editor): give it
`&magic_peek` there too.

Your base layer should now look like this:

![The three keys show "Custom" in orange](images/3-result.png)

## 3. Build and flash

1. Click **Save and Build** and download the `.uf2` file.
2. Flash **both halves**, right half first: switch the half off, connect USB, hold the bootloader key
   combination from the Go60 manual while switching it on, and copy the `.uf2` onto the drive that appears.

## 4. Teach the app

Menu-bar icon → **Set Up Layer Keys…**, then hold each highlighted key when asked.

Done: hold a layer key on its own and that layer pops up on screen. Your keys work exactly as before;
the Magic key now shows the status lights on a **double**-tap.

## If something goes wrong

- **Save and Build fails:** check that you pasted the whole code, and that the three custom values have
  no typos (including the `&`).
- **Your layers have other names** than Magic, SymbolNav and Keypad: replace those names in the pasted
  code (`LAYER_Magic` and so on) with yours.
- **Nothing pops up:** run **Set Up Layer Keys…** again. If it says nothing arrived from the keyboard,
  the new firmware isn't on both halves yet.
