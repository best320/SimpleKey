#!/bin/bash
# 在 macOS 上本地打包未签名 ipa（需要 Xcode + XcodeGen）
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "未找到 xcodegen，正在安装…"
  brew install xcodegen
fi

xcodegen generate

xcodebuild \
  -project SimpleKey.xcodeproj \
  -scheme SimpleKey \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGN_IDENTITY="" \
  build

rm -rf Payload SimpleKey-unsigned.ipa
mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/SimpleKey.app Payload/
zip -qry SimpleKey-unsigned.ipa Payload

echo "完成：$(pwd)/SimpleKey-unsigned.ipa"
