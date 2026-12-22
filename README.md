# My Keyboard (iOS)

A custom iOS keyboard extension. The `.xcodeproj` is generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen), so no Mac is needed to edit the project.

- Change the language/layout: edit `Shared/Layout.swift` and `PrimaryLanguage` in `project.yml`.
- The keyboard has 4 layers: Base, Shift (toggled by the shift key), and Numbers/Symbols
  (toggled by the "123"/"ABC" key, with "#+=" swapping between the two numbers pages) —
  the same structure as Apple's own keyboard.
- There's no emoji panel in this app, and none is needed: once this keyboard is added in
  Settings, the system's own Emoji keyboard can be enabled alongside it, and the globe key
  cycles between all enabled keyboards, Emoji included.

## Themes

`Shared/Theme.swift` defines 4 solid-color themes (System, Midnight, Ocean, Blossom) — no
images, since keyboard extensions run under a strict memory cap. "System" uses semantic UIKit
colors and already adapts to light/dark mode for free; the other three are a fixed look
regardless of system appearance.

The app and the extension are separate processes, so the picker in the app (`ContentView`)
writes the choice to a shared `UserDefaults` suite via an **App Group**
(`group.com.example.mykeyboard`, declared in `project.yml`'s `entitlements` for both targets) —
change that group ID to match your own bundle ID prefix if you change `bundleIdPrefix`. The
app's own preview re-themes immediately; the extension reads the shared value once when it's
created, so a change applies the next time you switch to this keyboard, not while it's already
open — the same as how real keyboard apps' theme settings behave.

Add a theme: add a `Theme` value and list it in `Theme.all`.
- Change the bundle IDs (`com.example...`) in `project.yml` before you sign for a real device.
- CI builds for the iOS Simulator on every push (no Apple account needed).
- Installing on a real iPhone needs an Apple Developer account and code signing.

## Seeing it without a Mac

Every push runs a UI test on a GitHub Actions macOS runner that launches the app (which embeds
the same `KeyboardKeysView` the extension uses), types the real word "ខ្មែរ" (Khmer) key by key,
and screenshots the result. Open the run under the **Actions** tab, scroll to **Artifacts**, and
download `keyboard-preview-screenshot` to see a PNG of the current keyboard UI. It's a static
screenshot, not interactive — to actually type with it you still need Xcode + Simulator (or a
real device) on a Mac.

## How Khmer composition works

No reordering logic lives in this app, and none needs to. In Unicode, a Khmer dependent vowel
is always stored *after* its consonant — even the vowels that are drawn to its left (េ ែ ៃ ោ ៅ) —
and a subscript consonant is stored as `U+17D2 COENG` followed by a plain consonant. The system
text renderer (CoreText on iOS, HarfBuzz in a browser) reorders and reshapes these automatically
via the font's Khmer OpenType rules, as long as the app inserts code points in that logical order.
`KeyboardKeysView` just inserts exactly what's tapped, so correct typing order is all that's
required — e.g. for ខ្មែរ: ខ, ្, ម, ែ, រ.

One consequence: tapping an out-of-order sequence (a vowel with no preceding consonant, say) is
expected to render as a dotted circle — that's the renderer correctly showing an incomplete
cluster, not a keyboard bug. `MyKeyboardUITests/ScreenshotTests.swift` types a real word for
exactly this reason, so its screenshot is a meaningful check of the font's shaping rather than an
artifact of an arbitrary tap sequence.
