# My Keyboard (iOS)

A custom iOS keyboard extension. The `.xcodeproj` is generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen), so no Mac is needed to edit the project.

- Change the language/layout: edit `Shared/Layout.swift` and `PrimaryLanguage` in `project.yml`.
- Khmer has 4 layers — Base, Shift (toggled by the shift key), and Numbers/Symbols (toggled by
  the "123"/"ABC" key, with "#+=" swapping between the two numbers pages) — the same
  Default/Shift/Khmer-Numeric/Arabic-Numeric structure used by Keyman's Khmer Angkor keyboard
  (see "Layout verification" below). A basic ABC (English) Base/Shift pair exists too, for
  mixed-language typing: the globe key switches language (Khmer ↔ ABC), independent of "123".
- The globe key keeps its normal iOS job too — switching to another *installed* keyboard, or a
  long press for the system's keyboard picker — since it still feeds the real touch event to
  `handleInputModeList`. There's no emoji panel in this app, and none is needed: enable the
  system's own Emoji keyboard alongside this one in Settings, and the globe key's long-press
  picker (or repeated taps, with other keyboards installed) reaches it like any other keyboard.
- Change the bundle IDs (`com.example...`) in `project.yml` before you sign for a real device.
- CI builds for the iOS Simulator on every push (no Apple account needed).
- Installing on a real iPhone needs an Apple Developer account and code signing.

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

## Layout verification

The original layout was a rough, alphabetical-ish starting point — not based on usage frequency
or checked against the actual Khmer character inventory. Two passes fixed that, both documented
in full at the top of `Shared/Layout.swift`:

1. **Frequency + ease-of-reach reorder.** Counted real key frequency across ~600 random Khmer
   Wikipedia articles, scored every position for two-thumb phone typing (inner rows/columns
   easier than edges), and assigned the most-frequent keys to Base and to the easiest spots,
   balancing left/right thumb load on ties.
2. **Character-set completeness, checked against a second keyboard.** Cross-referencing the
   Khmer Unicode block plus corpus frequency found the keyboard was missing two real consonants
   (ឋ, ឍ) and 9 commonly-used vowel signs/diacritics entirely, and had a duplicate ("ម" on both
   Base and Shift). [Keyman's Khmer Angkor](https://help.keyman.com/keyboard/khmer_angkor) — a
   well-documented, actively-maintained Khmer input method from SIL, a linguistics-software
   organization — was used to decide *where* the fixes should go, rather than guessing: its touch
   layout uses the same Default/Shift/Khmer-Numeric/Arabic-Numeric structure as this keyboard,
   puts additional diacritics on Shift, groups independent vowels on the Numeric page, and
   explicitly classifies some characters as "discouraged/obsolete" or "used in minority
   languages" rather than mainstream Khmer (which is where "ឞ" went — removed, not relocated).

This is corpus- and reference-keyboard-informed, not a linguist's review. If a native Khmer
speaker tries it and something types awkwardly, that's a real signal this didn't fully capture —
worth an issue or a direct edit to `Shared/Layout.swift`.

Also worth knowing: **iOS ships its own Khmer keyboard** (Settings → General → Keyboard →
Keyboards → Add New Keyboard → Khmer), modeled on the same NiDA standard Keyman's layout is
based on. This project exists to be customized (layout, theming, whatever's next) — if all you
want is a correct, ready-made Khmer input method, that one's already on the device for free.

## Word completion

`Shared/WordList.swift` holds a small, frequency-ordered Khmer word list; `KeyboardKeysView`
tracks the word currently being typed (resets on space, return, or any Numbers/Symbols key) and
shows up to 3 matching completions in a bar above the keys. Tapping one deletes the partial word
and inserts the full word plus a trailing space.

The list itself (144 words) comes from the same Wikipedia corpus as the layout reorder, split on
`U+200B` (ZERO WIDTH SPACE) — the character Khmer text actually uses to mark word boundaries,
since the script doesn't put spaces between every word — rather than guessed or typed by hand.
Kept only words appearing in at least 2 different articles, which filters out most names that
just repeat heavily within a single biography page. This is real data from a small sample, not a
proper dictionary: expect gaps, and the occasional entry that's actually two words that happened
to run together with no boundary marker between them in the source text (Khmer's word-boundary
marking is inconsistent even in real writing). Swap in a proper word-frequency list for real use.

Word tracking lives entirely in `KeyboardKeysView` itself, by watching inserts/deletes rather
than reading the text field back (which would need `textDocumentProxy`, which this view
deliberately has no knowledge of — see its header comment). That means it can drift from what's
actually in the text field if the user taps elsewhere to move the cursor — an accepted tradeoff
for a from-scratch suggestion feature, not something this project tries to fully solve.
