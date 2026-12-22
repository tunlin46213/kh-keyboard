import UIKit

/// Solid-color/gradient-free themes only — no images or textures. Keyboard
/// extensions run under a strict memory cap (Apple doesn't publish an exact
/// number, but ~50MB is the commonly observed ceiling before the system
/// kills the process), so the safest way to offer visual variety is colors,
/// not bitmaps.
struct Theme: Equatable {
    let id: String
    let name: String
    let keyboardBackground: UIColor
    let keyBackground: UIColor
    let specialKeyBackground: UIColor
    let keyText: UIColor

    static func == (lhs: Theme, rhs: Theme) -> Bool { lhs.id == rhs.id }

    /// Uses semantic UIKit colors, so this one already adapts to the
    /// system's light/dark setting for free — no extra work needed for
    /// basic dark mode support.
    static let system = Theme(
        id: "system", name: "System",
        keyboardBackground: .systemBackground,
        keyBackground: .systemBackground,
        specialKeyBackground: .systemGray3,
        keyText: .label
    )

    static let midnight = Theme(
        id: "midnight", name: "Midnight",
        keyboardBackground: UIColor(red: 0.07, green: 0.09, blue: 0.14, alpha: 1),
        keyBackground: UIColor(red: 0.15, green: 0.17, blue: 0.23, alpha: 1),
        specialKeyBackground: UIColor(red: 0.22, green: 0.25, blue: 0.32, alpha: 1),
        keyText: UIColor(white: 0.95, alpha: 1)
    )

    static let ocean = Theme(
        id: "ocean", name: "Ocean",
        keyboardBackground: UIColor(red: 0.90, green: 0.97, blue: 0.98, alpha: 1),
        keyBackground: .white,
        specialKeyBackground: UIColor(red: 0.70, green: 0.88, blue: 0.90, alpha: 1),
        keyText: UIColor(red: 0.02, green: 0.25, blue: 0.30, alpha: 1)
    )

    static let blossom = Theme(
        id: "blossom", name: "Blossom",
        keyboardBackground: UIColor(red: 1.00, green: 0.95, blue: 0.96, alpha: 1),
        keyBackground: .white,
        specialKeyBackground: UIColor(red: 0.98, green: 0.80, blue: 0.84, alpha: 1),
        keyText: UIColor(red: 0.35, green: 0.08, blue: 0.16, alpha: 1)
    )

    static let all: [Theme] = [.system, .midnight, .ocean, .blossom]

    static func byID(_ id: String) -> Theme {
        all.first(where: { $0.id == id }) ?? .system
    }

    // MARK: sharing the selection between the host app and the extension
    //
    // These run as two separate processes, so a plain UserDefaults write in
    // the app is invisible to the extension. An App Group gives both a
    // shared UserDefaults suite instead. The extension reads this once when
    // it's created (the usual "theme applies next time you switch to this
    // keyboard" behavior); the app's live preview re-reads it immediately
    // via KeyboardKeysView.setTheme(_:).

    private static let suiteName = "group.com.example.mykeyboard"
    private static let storageKey = "selectedThemeID"

    static var current: Theme {
        byID(UserDefaults(suiteName: suiteName)?.string(forKey: storageKey) ?? system.id)
    }

    static func select(_ theme: Theme) {
        UserDefaults(suiteName: suiteName)?.set(theme.id, forKey: storageKey)
    }
}
