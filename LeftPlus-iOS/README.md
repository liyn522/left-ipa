# Left+ (iOS)

Left+ 的 iOS 版本：**加密隐私空间**。SwiftUI 写的完整 Xcode 工程，可直接 `Run`，也可 archive / 打未签名 IPA 交给自签工具。

> 先说清楚：iOS 上做不出 Android 版 Left+ 那种「在一个 App 里运行别的 App」的应用分身（系统禁止加载第三方 App 的可执行代码，签名校验也是强制的）。这个工程复刻的是它另一条主线：隐私空间 + 加密保险箱。真正的多开在 iOS 上只能靠**给同一个 IPA 换 Bundle ID 重新签名**，脚本见 `Tools/clone_multiopen.sh`。

## 功能

| 模块 | 状态 |
| --- | --- |
| 照片 / 视频导入（相册多选、文件 App） | ✅ |
| AES-256-GCM 加密落盘，密钥存 Keychain | ✅ |
| 缩略图网格、全屏查看、视频播放 | ✅ |
| 导出（分享面板）、删除、占用统计 | ✅ |
| 密码解锁（4–8 位数字） | ✅ |
| Face ID / Touch ID 解锁 | ✅ |
| 计算器伪装入口（输密码 + `=` 解锁，长按数字区触发面容） | ✅ |
| 深色模式 / 主题切换 | ✅ |
| 中英双语（系统语言自动切换） | ✅ |
| 退到后台自动上锁 | ✅ |
| Wi‑Fi 局域网互传 | ⬜ 未实现（v1 用系统分享/文件 App 替代） |
| 应用分身 / 多开 | ❌ iOS 系统层面不可能，见上方说明 |

## 直接用 Xcode 跑

1. 双击 `LeftPlus.xcodeproj`（Xcode 15 及以上）。
2. 选中 `LeftPlus` target → `Signing & Capabilities` → 勾上你自己的 Team，Bundle ID 可改成 `com.你的名字.leftplus`。
3. 选真机 → `Run`。

首次启动会让你设置进入密码；之后每次打开都是一个计算器，输入密码再按 `=` 进入保险箱。

## 出 IPA（三条路）

**A. 自己 Mac 上打未签名包**

```bash
chmod +x Tools/build_unsigned_ipa.sh
./Tools/build_unsigned_ipa.sh
# 产物：out/LeftPlus-unsigned.ipa
```

然后用 Sideloadly / AltStore / SideStore 自签安装（需要 Apple ID 或开发者证书），越狱/TrollStore 设备可直接装。

**B. 用 GitHub Actions 白嫖 macOS 构建机**

把整个目录推到 GitHub，`.github/workflows/ios-build.yml` 会自动在 `macos-14` 上编译并把 `LeftPlus-unsigned.ipa` 作为 artifact 传上来。

**C. 有证书就正式打包**

Xcode → `Product > Archive` → `Distribute App`（Ad Hoc / Development / App Store 按你的证书选）。

## 做多开（第二份同名 App）

```bash
./Tools/clone_multiopen.sh 原版.ipa com.xxx.yyy.2 "第二个"
```

要点：

- **必须是已解密的 IPA**。App Store 下载的 IPA 带 FairPlay 加密，直接换 ID 重签会闪退（未越狱无法解密，只能从越狱设备 dump 或找现成解密包）。
- 只换 Bundle ID 不重签 = 待签包，交给 Sideloadly / AltStore / TrollStore 完成签名。
- 传第 4 个参数（证书名）脚本会直接 `codesign`，企业证书还需要 `PROFILE_PATH`（描述文件）和可选 `ENTITLEMENTS`。
- 有些 App（微信、银行类）有越狱/多开检测，第二个包可能登录受限，这一点任何重签方案都一样。

## 目录

```
LeftPlus-iOS/
├── LeftPlus.xcodeproj/project.pbxproj   # 手写工程文件，Xcode 14+ 可开
├── LeftPlus/
│   ├── LeftPlusApp.swift
│   ├── Core/            AppState / Keychain / CryptoManager
│   ├── Models/          VaultItem
│   ├── Services/        VaultStore（加密落盘）/ VideoFile（相册取视频）
│   ├── Views/           Root / 计算器锁屏 / 保险箱 / 详情 / 设置
│   ├── Assets.xcassets  图标（蓝色锁 + 号）
│   └── en.lproj/        英文文案（中文即 key）
├── project.yml          # XcodeGen 备用配置
├── Tools/               打包 / 多开脚本
└── .github/workflows/   macOS CI 构建
```

工程文件是脚本生成的，如果 Xcode 打开报异常，直接 `brew install xcodegen && xcodegen generate` 用 `project.yml` 重新生成一份即可。

## 安全说明

- 文件用 AES-256-GCM 加密，密钥 32 字节随机生成，保存在 Keychain（`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`，不随 iCloud 同步）。
- 密码明文存 Keychain，靠系统钥匙串保护；要更硬可改成存 PBKDF2/Argon2 派生值，但会拖慢解锁。
- 解密只发生在内存和临时目录，视频播放结束会删临时文件；App 被卸载后密钥随之消失，**文件无法恢复**，重要内容记得导出备份。
- 「计算器伪装」只是入口伪装，不是把 App 从系统层面隐藏；iPhone 上想彻底藏起来请用「屏幕使用时间」限制或把 App 移出资源库。
