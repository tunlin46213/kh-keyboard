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

    func makeUIView(context: Context) -> KeyboardKeysView {
        let v = KeyboardKeysView()
        v.accessibilityIdentifier = "KeyboardPreview"
        v.onInsert = { s in typed += s }
        v.onDelete = { if !typed.isEmpty { typed.removeLast() } }
        v.onReturn = { typed += "\n" }
        return v
    }

    func updateUIView(_ uiView: KeyboardKeysView, context: Context) {}
}

struct ContentView: View {
    @State private var typed = ""
    @State private var installedText = ""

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

            Text("Preview (tap below — this is the real keyboard view):")
                .font(.subheadline)

            Text(typed.isEmpty ? " " : typed)
                .accessibilityIdentifier("TypedTextLabel")
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color(.secondarySystemBackground)))

            KeyboardPreview(typed: $typed)
                .frame(height: 226)

            Spacer()
        }
        .padding()
    }
}
