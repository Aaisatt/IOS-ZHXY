#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "缺少 xcodegen，请先执行：brew install xcodegen"
  exit 1
fi

xcodegen generate

rm -rf build
xcodebuild \
  -project KuguaYN.xcodeproj \
  -scheme KuguaYN \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -archivePath build/KuguaYN.xcarchive \
  archive \
  CODE_SIGN_IDENTITY="" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  DEVELOPMENT_TEAM="" \
  2>&1 | tee build_xcodebuild.log

APP="build/KuguaYN.xcarchive/Products/Applications/KuguaYN.app"
if [ ! -d "$APP" ]; then
  echo "未找到 $APP，归档失败"
  exit 1
fi

rm -rf build/Payload
mkdir -p build/Payload
cp -R "$APP" build/Payload/

(cd build && zip -qry KuguaYN.ipa Payload)

echo "完成：$(pwd)/build/KuguaYN.ipa（未签名，请用你自己的证书签名）"
ls -lh build/KuguaYN.ipa
