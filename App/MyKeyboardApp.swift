import SwiftUI

@main
struct MyKeyboardApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @State private var text = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("My Keyboard").font(.largeTitle).bold()
            Text("""
            1. Settings → General → Keyboard → Keyboards → Add New Keyboard
            2. Choose "My Keyboard"
            3. In any text field, tap the 🌐 key to switch to it
            """)
            TextField("Try typing here", text: $text)
                .textFieldStyle(.roundedBorder)
        }
        .padding()
    }
}
