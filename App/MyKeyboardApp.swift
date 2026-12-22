import SwiftUI
import UIKit

@main
struct MyKeyboardApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

/// Wraps the shared KeyboardKeysView so the host app can show a live,
/// tappable preview of the exact same keyboard UI the extension uses —
/// no "enable this keyboard in Settings" step required to see it.
struct KeyboardPreview: UIViewRepresentable {
    @Binding var typed: String
    var themeID: String

    func makeUIView(context: Context) -> KeyboardKeysView {
        let v = KeyboardKeysView()
        v.accessibilityIdentifier = "KeyboardPreview"
        v.onInsert = { s in typed += s }
        v.onDelete = { if !typed.isEmpty { typed.removeLast() } }
        v.onReturn = { typed += "\n" }
        return v
    }

    // Called on every SwiftUI state change, not just a theme change (typing
    // a letter re-renders this too) — KeyboardKeysView.setTheme(_:) already
    // no-ops when the theme didn't actually change, so this stays cheap.
    func updateUIView(_ uiView: KeyboardKeysView, context: Context) {
        uiView.setTheme(Theme.byID(themeID))
    }
}

struct ThemeSwatch: View {
    let theme: Theme
    let selected: Bool

    var body: some View {
        Circle()
            .fill(Color(theme.keyBackground))
            .frame(width: 32, height: 32)
            .overlay(
                Circle()
                    .strokeBorder(selected ? Color.accentColor : Color(.separator), lineWidth: selected ? 3 : 1)
            )
            .overlay(
                // a sliver of the special-key color so a near-white theme
                // (Ocean/Blossom) still reads as distinct from plain white
                Circle()
                    .trim(from: 0.5, to: 1)
                    .fill(Color(theme.specialKeyBackground))
            )
            .accessibilityLabel(theme.name)
    }
}

struct ContentView: View {
    @State private var typed = ""
    @State private var themeID = Theme.current.id

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("My Keyboard").font(.largeTitle).bold()

            Text("""
            1. Settings → General → Keyboard → Keyboards → Add New Keyboard
            2. Choose "My Keyboard"
            3. In any text field, tap the 🌐 key to switch to it
            """)
            .font(.footnote)
            .foregroundStyle(.secondary)

            Text("Theme").font(.subheadline)
            HStack(spacing: 12) {
                ForEach(Theme.all, id: \.id) { theme in
                    Button {
                        Theme.select(theme)
                        themeID = theme.id
                    } label: {
                        ThemeSwatch(theme: theme, selected: themeID == theme.id)
                    }
                    .accessibilityIdentifier("theme-\(theme.id)")
                }
            }

            Text("Preview (tap below — this is the real keyboard view):")
                .font(.subheadline)

            Text(typed.isEmpty ? " " : typed)
                .accessibilityIdentifier("TypedTextLabel")
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemBackground)))

            // Must match KeyboardKeysView's own internal height constraint
            // (282 for the key rows + 38 for the suggestion bar + 4
            // spacing) — SwiftUI's frame and the view's own Auto Layout
            // constraint would otherwise fight each other.
            KeyboardPreview(typed: $typed, themeID: themeID)
                .frame(height: 324)

            Spacer()
        }
        .padding()
    }
}
