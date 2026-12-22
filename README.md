# My Keyboard (iOS)

A custom iOS keyboard extension. The `.xcodeproj` is generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen), so no Mac is needed to edit the project.

- Change the language/layout: edit `Shared/Layout.swift` and `PrimaryLanguage` in `project.yml`.
- Change the bundle IDs (`com.example...`) in `project.yml` before you sign for a real device.
- CI builds for the iOS Simulator on every push (no Apple account needed).
- Installing on a real iPhone needs an Apple Developer account and code signing.

## Seeing it without a Mac

Every push runs a UI test on a GitHub Actions macOS runner that launches the app (which embeds
the same `KeyboardKeysView` the extension uses), taps a few keys, and screenshots it. Open the
run under the **Actions** tab, scroll to **Artifacts**, and download `keyboard-preview-screenshot`
to see a PNG of the current keyboard UI. It's a static screenshot, not interactive — to actually
type with it you still need Xcode + Simulator (or a real device) on a Mac.
