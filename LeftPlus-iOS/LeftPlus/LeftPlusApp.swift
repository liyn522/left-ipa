import SwiftUI

@main
struct LeftPlusApp: App {
    @StateObject private var app = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .preferredColorScheme(app.colorScheme)
        }
    }
}
