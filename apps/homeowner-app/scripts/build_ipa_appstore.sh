#!/usr/bin/env bash
# Build an App Store / TestFlight IPA and fix objective_c.framework simulator slices.
# See: https://github.com/flutter/flutter/issues/185667
set -euo pipefail

export DEVELOPER_DIR="${DEVELOPER_DIR:-$(xcode-select -p 2>/dev/null || true)}"
export PATH="${DEVELOPER_DIR:+$DEVELOPER_DIR/usr/bin:}$PATH"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ARCHIVE="${APP_DIR}/build/ios/archive/Runner.xcarchive"
IPA_DIR="${APP_DIR}/build/ios/ipa"
EXPORT_PLIST="${APP_DIR}/ios/ExportOptions-appstore.plist"
DEPLOY_TARGET="15.0"
# Current Xcode SDK for LC_BUILD_VERSION (adjust if export fails).
SDK_VERSION="$(xcrun --sdk iphoneos --show-sdk-version 2>/dev/null || echo "18.0")"

cd "$APP_DIR"

command -v flutter >/dev/null || { echo "flutter not in PATH"; exit 1; }
command -v xcodebuild >/dev/null || { echo "xcodebuild not in PATH"; exit 1; }

fix_objective_c_framework() {
  local fw="${ARCHIVE}/Products/Applications/Runner.app/Frameworks/objective_c.framework/objective_c"
  if [[ ! -f "$fw" ]]; then
    echo "objective_c.framework not in archive (skip strip)"
    return 0
  fi

  echo "=== Fixing objective_c.framework for device ==="
  local archs
  archs="$(lipo -archs "$fw" 2>/dev/null || true)"
  echo "  Architectures: ${archs:-unknown}"

  if echo "$archs" | grep -q x86_64; then
    lipo -remove x86_64 "$fw" -output "${fw}.tmp"
    mv "${fw}.tmp" "$fw"
    echo "  Removed x86_64 slice"
  fi

  local platform
  platform="$(vtool -show-build "$fw" 2>/dev/null | awk '/platform / {print $2; exit}')"
  if [[ -n "$platform" && "$platform" != "IOS" ]]; then
    vtool -set-build-version ios "$DEPLOY_TARGET" "$SDK_VERSION" -replace \
      -output "${fw}.tmp" "$fw"
    mv "${fw}.tmp" "$fw"
    echo "  Fixed platform tag: ${platform} -> IOS"
  fi

  vtool -show-build "$fw" 2>/dev/null | grep -E 'platform |minos ' || true
  lipo -archs "$fw" 2>/dev/null || true
}

echo "=== Clean (drops stale simulator native-asset cache) ==="
flutter clean
rm -rf \
  "${APP_DIR}/build/ios" \
  "${APP_DIR}/.dart_tool/hooks_runner" \
  "${APP_DIR}/ios/build"
# DerivedData can retain wrong slices after sim/device alternation.
rm -rf "${HOME}/Library/Developer/Xcode/DerivedData"/Runner-* 2>/dev/null || true

echo "=== Dependencies ==="
flutter pub get
(cd ios && pod install)

echo "=== Archive (release) ==="
flutter build ipa --release --export-options-plist="$EXPORT_PLIST"

if [[ ! -d "$ARCHIVE" ]]; then
  echo "Archive missing at $ARCHIVE"
  exit 1
fi

fix_objective_c_framework

echo "=== Re-export IPA (re-sign after framework fix) ==="
rm -rf "$IPA_DIR"
mkdir -p "$IPA_DIR"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportPath "$IPA_DIR" \
  -exportOptionsPlist "$EXPORT_PLIST" \
  -allowProvisioningUpdates

IPA="$(find "$IPA_DIR" -maxdepth 1 -name '*.ipa' -print -quit)"
if [[ -z "$IPA" ]]; then
  echo "No .ipa in $IPA_DIR"
  exit 1
fi

VERSION="$(grep -E '^\s*version:' pubspec.yaml | head -1 | sed 's/.*version:[[:space:]]*//; s/+/-build/')"
DEST_DIR="${HOME}/Desktop/GetEstimates-Homeowner-${VERSION}"
mkdir -p "$DEST_DIR"
DESK="${DEST_DIR}/GetEstimates-Homeowner-${VERSION}.ipa"
cp "$IPA" "$DESK"
echo ""
echo "=== Done ==="
echo "IPA: $DESK"
ls -lh "$DESK"
