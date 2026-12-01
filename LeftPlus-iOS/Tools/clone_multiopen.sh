#!/usr/bin/env bash
# 把一份 IPA 改成新的 BundleID / 显示名，做出“第二个微信/第二个 Left+”这种多开包。
#
# 用法：
#   ./clone_multiopen.sh 输入.ipa 新BundleID [新显示名] [签名证书名]
#
# 例：./clone_multiopen.sh WeChat.ipa com.tencent.xin.2 "微信2" "iPhone Developer: xxx (TEAMID)"
#
# 注意：App Store 下载的 IPA 带 FairPlay 加密，必须先解密（自备已解密 IPA），否则装上也闪退。
set -euo pipefail

IPA="${1:?输入 IPA 路径}"
NEW_ID="${2:?新 BundleID，例如 com.tencent.xin.2}"
NEW_NAME="${3:-}"
IDENTITY="${4:-}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

unzip -q "$IPA" -d "$WORK/app"
APP="$(/usr/bin/find "$WORK/app/Payload" -maxdepth 1 -name '*.app' | head -1)"
[ -n "$APP" ] || { echo "IPA 结构不对：找不到 Payload/*.app"; exit 1; }

INFO="$APP/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $NEW_ID" "$INFO"
[ -n "$NEW_NAME" ] && /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $NEW_NAME" "$INFO" || true

# 清掉旧签名（含 App 内的 Framework / PlugIns）
/usr/bin/find "$APP" -name "_CodeSignature" -prune -exec rm -rf {} + || true
/usr/bin/find "$APP" -name "embedded.mobileprovision" -delete || true

if [ -n "$IDENTITY" ]; then
  echo "用证书重签：$IDENTITY"
  # 如使用企业/描述文件签名，先把 mobileprovision 放到 App 里
  [ -n "${PROFILE_PATH:-}" ] && cp "$PROFILE_PATH" "$APP/embedded.mobileprovision"

  ENT=""
  if [ -n "${ENTITLEMENTS:-}" ] && [ -f "${ENTITLEMENTS:-}" ]; then
    ENT="--entitlements $ENTITLEMENTS"
  fi

  /usr/bin/find "$APP/Frameworks" -name "*.framework" -o -name "*.dylib" 2>/dev/null | while read -r fw; do
    /usr/bin/codesign --force --sign "$IDENTITY" $ENT "$fw"
  done
  /usr/bin/find "$APP" -name "*.appex" 2>/dev/null | while read -r ext; do
    /usr/bin/codesign --force --sign "$IDENTITY" $ENT "$ext"
  done
  /usr/bin/codesign --force --sign "$IDENTITY" $ENT "$APP"
  /usr/bin/codesign --verify --deep --strict "$APP" && echo "签名校验通过"
else
  echo "跳过签名：输出的是待签包，交给 Sideloadly/AltStore/TrollStore 完成签名。"
fi

OUT="$(dirname "$IPA")/$(basename "$APP" .app)-$NEW_ID.ipa"
mkdir -p "$WORK/out/Payload"
cp -R "$APP" "$WORK/out/Payload/"
( cd "$WORK/out" && /usr/bin/zip -qr "$OUT" Payload )

echo "✅ 生成：$OUT"
