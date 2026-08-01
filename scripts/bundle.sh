#!/usr/bin/env bash
set -euo pipefail

CONFIG="${1:-release}"
APP_NAME="Ppobasseo"
APP_BUNDLE="build/${APP_NAME}.app"
DERIVED_DATA=".xcbuild"

# Build with xcodebuild, not `swift build`. The two build systems generate
# different Bundle.module accessors for package resources (KeyboardShortcuts
# localizations): SwiftPM's variant only searches the app-bundle ROOT — where
# codesign forbids extra files ("unsealed contents present in the bundle
# root") — plus this machine's absolute build path, so an app assembled from
# a `swift build` binary fatal-errors on any other Mac the moment a package
# resource loads (e.g. opening Settings). Xcode's variant searches
# Contents/Resources, which is both signable and portable.
case "${CONFIG}" in
  release) XCODE_CONFIG="Release" ;;
  debug) XCODE_CONFIG="Debug" ;;
  *) echo "Unknown config '${CONFIG}' (expected release or debug)"; exit 1 ;;
esac
BUILD_DIR="${DERIVED_DATA}/Build/Products/${XCODE_CONFIG}"

# Code-signing identity.
# A stable identity (e.g. a self-signed "Ppobasseo Self Signed" cert) keeps the
# app's Designated Requirement constant across rebuilds, so the macOS
# Accessibility (auto-paste) permission persists instead of resetting every
# build the way ad-hoc signing does. Falls back to ad-hoc ("-") if no stable
# identity is available. Override with PPOBASSEO_SIGN_IDENTITY.
SIGN_IDENTITY="${PPOBASSEO_SIGN_IDENTITY:-}"
if [[ -z "${SIGN_IDENTITY}" ]]; then
  if security find-identity -v -p codesigning 2>/dev/null | grep -q "Ppobasseo Self Signed"; then
    SIGN_IDENTITY="Ppobasseo Self Signed"
  else
    SIGN_IDENTITY="-"
  fi
fi

# xcodebuild needs a full Xcode; with only Command Line Tools selected it
# fails with a confusing error, so check up front with a pointer to the fix.
if ! xcodebuild -version >/dev/null 2>&1; then
  echo "error: xcodebuild requires full Xcode (active developer dir: $(xcode-select -p))." >&2
  echo "Install Xcode, then: sudo xcode-select -s /Applications/Xcode.app/Contents/Developer" >&2
  exit 1
fi

echo "==> Building (${XCODE_CONFIG} via xcodebuild)"
xcodebuild -quiet \
  -scheme "${APP_NAME}" \
  -configuration "${XCODE_CONFIG}" \
  -destination "platform=macOS" \
  -derivedDataPath "${DERIVED_DATA}" \
  CODE_SIGNING_ALLOWED=NO \
  build

echo "==> Assembling ${APP_BUNDLE}"
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"
# 앱 수준 언어 지원 선언 — 빈 lproj 마커가 없으면 시스템이 앱 언어를 개발 언어(ko)로
# 고정해 하위 리소스 번들까지 영어 선택이 막힌다 (CFBundleLocalizations와 이중 안전장치)
mkdir -p "${APP_BUNDLE}/Contents/Resources/ko.lproj" "${APP_BUNDLE}/Contents/Resources/en.lproj"

cp "${BUILD_DIR}/${APP_NAME}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "Resources/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
# NOTE(SDK adaptation): AppIcon.icns is a Task 12 deliverable (design/render-icon.swift),
# not yet present at this task's point in the build order — copy it if it exists so
# this script needs no further edits once Task 12 lands, but don't fail the bundle
# without it (Info.plist's CFBundleIconFile=AppIcon simply falls back to the generic
# app icon in the meantime).
if [[ -f "Resources/AppIcon.icns" ]]; then
  cp "Resources/AppIcon.icns" "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
else
  echo "warning: Resources/AppIcon.icns not found — bundling without a custom app icon (Task 12)." >&2
fi
# Liquid Glass 레이어드 아이콘(macOS 26) — design/build-icon.sh 산출물.
# CFBundleIconName=AppIcon이 Assets.car의 레이어드 아이콘을 가리킨다(icns는 레거시 폴백).
if [[ -f "Resources/Assets.car" ]]; then
  cp "Resources/Assets.car" "${APP_BUNDLE}/Contents/Resources/Assets.car"
fi

# Package resource bundles, found via Bundle.main.resourceURL at runtime.
copied_bundles=0
for resource_bundle in "${BUILD_DIR}"/*.bundle; do
  [[ -e "${resource_bundle}" ]] || continue
  cp -R "${resource_bundle}" "${APP_BUNDLE}/Contents/Resources/"
  copied_bundles=$((copied_bundles + 1))
done
# An app without its package resource bundles launches here (the dev .build
# fallback exists) but fatal-errors on every other Mac — fail loudly instead.
if [[ "${copied_bundles}" -eq 0 ]]; then
  echo "error: no package resource bundles found in ${BUILD_DIR} — the derived-data layout may have changed." >&2
  exit 1
fi

# Sparkle is a dynamic framework (binary xcframework artifact), linked only
# into the Ppobasseo (GitHub) target — see Package.swift; embed it and point
# @rpath at Contents/Frameworks, which the SwiftPM-built executable doesn't
# carry by default. Without this the GitHub build fails to launch at all
# (dyld: Library not loaded: @rpath/Sparkle.framework). The App Store build
# (scripts/appstore.sh, scheme PpobasseoAppStore) never links Sparkle, so no
# Sparkle.framework exists in ITS build products to copy — the exclusion is
# automatic, not something appstore.sh has to filter out.
SPARKLE_FRAMEWORK=""
for candidate in "${BUILD_DIR}/Sparkle.framework" "${BUILD_DIR}/PackageFrameworks/Sparkle.framework"; do
  [[ -d "${candidate}" ]] && SPARKLE_FRAMEWORK="${candidate}" && break
done
if [[ -z "${SPARKLE_FRAMEWORK}" ]]; then
  echo "error: Sparkle.framework not found in ${BUILD_DIR} — auto-updates would crash the app at launch." >&2
  exit 1
fi
mkdir -p "${APP_BUNDLE}/Contents/Frameworks"
cp -R "${SPARKLE_FRAMEWORK}" "${APP_BUNDLE}/Contents/Frameworks/"
# add_rpath fails if the entry already exists — harmless, so tolerate it.
install_name_tool -add_rpath "@executable_path/../Frameworks" \
  "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}" 2>/dev/null || true

if [[ "${SIGN_IDENTITY}" == "-" ]]; then
  echo "==> Ad-hoc code signing (no stable identity found — Accessibility grant will reset each build)"
else
  echo "==> Code signing with identity: ${SIGN_IDENTITY}"
fi
codesign --force --deep --sign "${SIGN_IDENTITY}" "${APP_BUNDLE}"

echo "==> Done: ${APP_BUNDLE}"

if [[ "${2:-}" == "install" ]]; then
  echo "==> Installing to /Applications"
  if [[ -d "/Applications/${APP_NAME}.app" ]]; then
    # 기존 번들을 rm -rf로 지우면 최근 macOS의 tccd가 앱 삭제로 보고
    # 마이크·손쉬운 사용 권한 레코드를 정리해 버린다 (서명 DR이 안정적이어도).
    # 번들 디렉터리는 남겨 두고 내용만 동기화해 권한을 보존한다.
    rsync -a --delete "${APP_BUNDLE}/" "/Applications/${APP_NAME}.app/"
  else
    cp -R "${APP_BUNDLE}" "/Applications/${APP_NAME}.app"
  fi
  echo "==> Installed: /Applications/${APP_NAME}.app"
fi
