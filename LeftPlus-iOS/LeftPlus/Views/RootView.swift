import SwiftUI

struct RootView: View {

    @EnvironmentObject private var app: AppState
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            if !app.hasPasscode {
                SetupPasscodeView()
            } else if app.isUnlocked {
                VaultHomeView(store: app.vault)
            } else {
                CalculatorLockView()
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                app.lock()
            }
        }
    }
}
