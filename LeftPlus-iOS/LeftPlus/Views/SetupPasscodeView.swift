import SwiftUI

struct SetupPasscodeView: View {

    @EnvironmentObject private var app: AppState

    @State private var code = ""
    @State private var confirmCode = ""
    @State private var step = 0
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Spacer()

            Text(step == 0 ? "设置进入密码" : "再输入一次")
                .font(.system(size: 30, weight: .bold))

            Text(step == 0
                 ? "密码用于进入 Left+ 隐私空间。第一次打开时会先看到计算器，输入密码加「=」即可解锁。"
                 : "确认刚才输入的密码。")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField("4–8 位数字", text: Binding(
                get: { step == 0 ? code : confirmCode },
                set: { newValue in
                    let filtered = String(newValue.filter { $0.isNumber }.prefix(8))
                    if step == 0 { code = filtered } else { confirmCode = filtered }
                    error = nil
                }
            ))
            .keyboardType(.numberPad)
            .textFieldStyle(.roundedBorder)
            .font(.system(size: 22, design: .rounded))

            if let error {
                Text(error).foregroundStyle(.red).font(.footnote)
            }

            Button {
                advance()
            } label: {
                Text(step == 0 ? "下一步" : "完成")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .disabled((step == 0 ? code : confirmCode).count < 4)

            Spacer()
            Spacer()
        }
        .padding(28)
        .background(Color(.systemGroupedBackground))
    }

    private func advance() {
        if step == 0 {
            step = 1
        } else if confirmCode == code {
            app.savePasscode(code)
        } else {
            error = "两次输入不一致，请重新确认"
            confirmCode = ""
        }
    }
}
