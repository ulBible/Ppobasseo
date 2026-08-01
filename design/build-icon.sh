#!/bin/bash
# Liquid Glass 레이어드 앱 아이콘 빌드 (macOS 26 표준)
#   design/AppIcon.icon (레이어 PNG + icon.json)
#     → Resources/Assets.car   (레이어드 아이콘 — macOS 26이 유리·6모드 렌더)
#     → Resources/AppIcon.icns (actool이 평탄화한 레거시 폴백)
# 글리프를 바꾸려면 render-icon-layers.swift 수정 후 이 스크립트 재실행.
set -euo pipefail
cd "$(dirname "$0")/.."

swift design/render-icon-layers.swift

OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
xcrun actool design/AppIcon.icon --compile "$OUT" \
  --output-format human-readable-text --warnings --errors \
  --output-partial-info-plist "$OUT/partial.plist" \
  --app-icon AppIcon --include-all-app-icons \
  --enable-on-demand-resources NO --development-region en \
  --target-device mac --minimum-deployment-target 26.0 --platform macosx

cp "$OUT/Assets.car" Resources/Assets.car
cp "$OUT/AppIcon.icns" Resources/AppIcon.icns
echo "wrote Resources/Assets.car, Resources/AppIcon.icns"
