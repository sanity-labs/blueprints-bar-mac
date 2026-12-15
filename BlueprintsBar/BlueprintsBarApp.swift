import SwiftUI

@main
struct BlueprintsBarApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        MenuBarExtra("Blueprints", systemImage: "square.stack.3d.up") {
            ContentView()
                .environment(appState)
        }
        .menuBarExtraStyle(.window)

        Window("Blueprints", id: "detached") {
            ContentView()
                .environment(appState)
        }
        .defaultSize(width: 480, height: 560)
    }
}
