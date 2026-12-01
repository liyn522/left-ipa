import SwiftUI

struct CalculatorLockView: View {

    @EnvironmentObject private var app: AppState

    @State private var display = "0"
    @State private var secret = ""
    @State private var wrongAttempts = 0
    @State private var hint: String?

    private let rows: [[String]] = [
        ["AC", "±", "%", "÷"],
        ["7", "8", "9", "×"],
        ["4", "5", "6", "−"],
        ["1", "2", "3", "+"],
        ["0", ".", "="]
    ]

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 40)

            VStack(alignment: .trailing, spacing: 8) {
                if let hint {
                    Text(hint)
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                Text(display)
                    .font(.system(size: 58, weight: .light, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.35)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .contentShape(Rectangle())
                    .onLongPressGesture(minimumDuration: 1.0) {
                        Task { await tryBiometric() }
                    }
            }
            .padding(.horizontal, 28)
            .padding(.bottom, 24)

            VStack(spacing: 12) {
                ForEach(rows, id: \.self) { row in
                    HStack(spacing: 12) {
                        ForEach(row, id: \.self) { key in
                            keyButton(key)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func keyButton(_ key: String) -> some View {
        Button {
            handle(key)
        } label: {
            Text(key)
                .font(.system(size: 28, weight: .medium, design: .rounded))
                .frame(maxWidth: .infinity)
                .frame(height: 68)
                .background(background(for: key))
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func background(for key: String) -> Color {
        switch key {
        case "AC", "±", "%":
            return Color(white: 0.35)
        case "÷", "×", "−", "+", "=":
            return Color.orange
        default:
            return Color(white: 0.22)
        }
    }

    private func handle(_ key: String) {
        switch key {
        case "AC":
            display = "0"
            secret = ""
            hint = nil
        case "=":
            attempt()
        case ".", "±", "%", "÷", "×", "−", "+":
            secret = ""
            display = key
        default:
            if display == "0" { display = "" }
            display += key
            secret += key
            if display.count > 9 {
                display = String(display.suffix(9))
            }
        }
    }

    private func attempt() {
        if app.verify(secret) {
            hint = nil
            return
        }
        wrongAttempts += 1
        secret = ""
        display = "0"
        if wrongAttempts >= 3 {
            hint = "密码不对"
        }
    }

    private func tryBiometric() async {
        if await app.biometricUnlock() {
            hint = nil
        } else {
            hint = "未开启面容解锁"
        }
    }
}
