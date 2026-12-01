import SwiftUI

struct SettingsView: View {

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var newCode = ""
    @State private var confirmCode = ""
    @State private var showChange = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("解锁") {
                    Toggle("面容 / 指纹解锁", isOn: Binding(
                        get: { app.useBiometric },
                        set: { app.setBiometric($0) }
                    ))
                    Button("修改进入密码") { showChange = true }
                }

                Section("外观") {
                    Picker("主题", selection: Binding(
                        get: { app.theme },
                        set: { app.setTheme($0) }
                    )) {
                        ForEach(AppState.Theme.allCases) { theme in
                            Text(theme.label).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("数据") {
                    LabeledContent("照片", value: "\(app.vault.imageCount) 个")
                    LabeledContent("视频", value: "\(app.vault.videoCount) 个")
                    LabeledContent("已占用", value: sizeText)
                    Text("内容使用 AES-256-GCM 加密，密钥保存在系统钥匙串，只在解锁后读取。")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("关于") {
                    LabeledContent("应用", value: "Left+")
                    LabeledContent("版本", value: "1.0")
                    Button("立即锁定") {
                        app.lock()
                        dismiss()
                    }
                }
            }
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .alert("提示", isPresented: Binding(
                get: { message != nil },
                set: { if !$0 { message = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(message ?? "")
            }
            .sheet(isPresented: $showChange) {
                changePasscodeSheet
            }
        }
    }

    private var changePasscodeSheet: some View {
        NavigationStack {
            Form {
                TextField("新密码（4–8 位数字）", text: $newCode)
                    .keyboardType(.numberPad)
                TextField("再输一次", text: $confirmCode)
                    .keyboardType(.numberPad)
                Button("保存") {
                    let code = String(newCode.filter { $0.isNumber })
                    guard code.count >= 4, code == String(confirmCode.filter { $0.isNumber }) else {
                        message = "两次输入不一致或长度不足 4 位"
                        return
                    }
                    app.savePasscode(code)
                    newCode = ""
                    confirmCode = ""
                    showChange = false
                    dismiss()
                }
            }
            .navigationTitle("修改密码")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { showChange = false }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var sizeText: String {
        let bytes = Double(app.vault.totalSize)
        if bytes < 1024 { return String(format: "%.0f B", bytes) }
        if bytes < 1024 * 1024 { return String(format: "%.1f KB", bytes / 1024) }
        if bytes < 1024 * 1024 * 1024 { return String(format: "%.1f MB", bytes / 1024 / 1024) }
        return String(format: "%.2f GB", bytes / 1024 / 1024 / 1024)
    }
}
