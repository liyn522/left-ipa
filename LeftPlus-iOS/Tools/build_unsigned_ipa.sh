#!/usr/bin/env bash
# 在 macOS 上打一个未签名 .ipa（给 Sideloadly / AltStore / TrollStore 自签用）
set -euo pipefail

PROJ_DIR="$(cd "$(dirname "$0")/.." && pwd)"
NAME="LeftPlus"
BUILD_DIR="$PROJ_DIR/build"
OUT_DIR="$PROJ_DIR/out"

rm -rf "$BUILD_DIR" "$OUT_DIR"
mkdir -p "$OUT_DIR"

cd "$PROJ_DIR"

xcodebuild \
  -project "$NAME.xcodeproj" \
  -target "$NAME" \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath "$BUILD_DIR/DerivedData" \
  SYMROOT="$BUILD_DIR/Products" \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

APP_PATH="$BUILD_DIR/Products/Release-iphoneos/$NAME.app"
[ -d "$APP_PATH" ] || { echo "构建产物不存在：$APP_PATH"; exit 1; }

WORK="$BUILD_DIR/payload"
mkdir -p "$WORK/Payload"
cp -R "$APP_PATH" "$WORK/Payload/"

( cd "$WORK" && /usr/bin/zip -qr "$OUT_DIR/$NAME-unsigned.ipa" Payload )

echo ""
echo "✅ 已生成：$OUT_DIR/$NAME-unsigned.ipa"
echo "   用 Sideloadly / AltStore / SideStore 自签安装即可；TrollStore 可直接装。"
