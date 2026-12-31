import SwiftUI

@main
struct GestaltForgeApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
        }
    }
}
