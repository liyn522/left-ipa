import SwiftUI
import LocalAuthentication

final class AppState: ObservableObject {

    enum Theme: String, CaseIterable, Identifiable {
        case system, light, dark

        var id: String { rawValue }

        var label: String {
            switch self {
            case .system: return "跟随系统"
            case .light: return "浅色"
            case .dark: return "深色"
            }
        }

        var colorScheme: ColorScheme? {
            switch self {
            case .system: return nil
            case .light: return .light
            case .dark: return .dark
            }
        }
    }

    @Published var isUnlocked = false
    @Published var hasPasscode = false
    @Published var useBiometric: Bool
    @Published var theme: Theme

    let vault = VaultStore()

    init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "leftplus.useBiometric") == nil {
            defaults.set(true, forKey: "leftplus.useBiometric")
        }
        useBiometric = defaults.bool(forKey: "leftplus.useBiometric")
        theme = Theme(rawValue: defaults.string(forKey: "leftplus.theme") ?? "") ?? .system
        hasPasscode = Keychain.get(Keychain.passcodeKey)?.isEmpty == false
    }

    var colorScheme: ColorScheme? { theme.colorScheme }

    func setBiometric(_ on: Bool) {
        useBiometric = on
        UserDefaults.standard.set(on, forKey: "leftplus.useBiometric")
    }

    func setTheme(_ theme: Theme) {
        self.theme = theme
        UserDefaults.standard.set(theme.rawValue, forKey: "leftplus.theme")
    }

    func savePasscode(_ code: String) {
        Keychain.set(code, for: Keychain.passcodeKey)
        hasPasscode = true
        isUnlocked = true
    }

    func verify(_ code: String) -> Bool {
        guard let saved = Keychain.get(Keychain.passcodeKey) else { return false }
        if saved == code {
            isUnlocked = true
            return true
        }
        return false
    }

    func biometricUnlock() async -> Bool {
        guard useBiometric else { return false }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }
        do {
            let ok = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "解锁 Left+ 隐私空间"
            )
            if ok { isUnlocked = true }
            return ok
        } catch {
            return false
        }
    }

    func lock() {
        isUnlocked = false
    }
}
