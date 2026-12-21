# My Keyboard (iOS)

A custom iOS keyboard extension. The `.xcodeproj` is generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen), so no Mac is needed to edit the project.

- Change the language/layout: edit `KeyboardExtension/Layout.swift` and `PrimaryLanguage` in `project.yml`.
- Change the bundle IDs (`com.example...`) in `project.yml` before you sign for a real device.
- CI builds for the iOS Simulator on every push (no Apple account needed).
- Installing on a real iPhone needs an Apple Developer account and code signing.
