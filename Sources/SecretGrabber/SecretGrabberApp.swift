import SwiftUI

@main
struct SecretGrabberApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        MenuBarExtra("SecretGrabber", systemImage: "key.fill") {
            MenuContent(state: state)
        }

        Window("SecretGrabber Settings", id: SettingsView.windowID) {
            SettingsView(state: state)
        }
        .windowResizability(.contentSize)
    }
}

private struct MenuContent: View {
    @ObservedObject var state: AppState
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let items = state.menuItems
        if items.isEmpty {
            Text("No items. Choose some in Settings.")
        } else {
            ForEach(items) { item in
                Button(item.label) { state.copy(item) }
            }
        }

        Divider()

        Button("Settings…") {
            openWindow(id: SettingsView.windowID)
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")

        Button("Quit SecretGrabber") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
