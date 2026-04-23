#!/usr/bin/env bash
# Sync latest code, build Debug for iOS Simulator, install + launch on device.
# Use this when `flutter run` finishes the build but the app never appears in Simulator.
set -euo pipefail

export DEVELOPER_DIR="${DEVELOPER_DIR:-$HOME/Applications/Xcode.app/Contents/Developer}"
# Required so xcrun (e.g. objective_c / native assets hooks) resolves SDK paths like non-interactive builds.
export PATH="$DEVELOPER_DIR/usr/bin:$PATH"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

DEVICE_ID="${1:-E6BB3D85-9401-4D54-8F6B-BBBE6A9F063E}"
BUNDLE_ID="app.getestimates.hw"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SIM_COPY="${HOME}/Developer/homeowner-app-sim"
APP="${SIM_COPY}/build/ios/iphonesimulator/Runner.app"

echo "Stopping stray Flutter/Xcode builds..."
pkill -f "flutter_tools.snapshot run" 2>/dev/null || true
pkill -f "flutter_tools.snapshot build ios" 2>/dev/null || true
pkill -f "xcodebuild.*Runner.xcworkspace" 2>/dev/null || true
sleep 2

command -v flutter >/dev/null || { echo "Add flutter to PATH."; exit 1; }

mkdir -p "$SIM_COPY"
echo "Syncing $PROJECT_ROOT -> $SIM_COPY ..."
rsync -a --delete \
  --exclude build/ \
  --exclude .dart_tool/ \
  --exclude android/.gradle/ \
  --exclude ios/Pods/ \
  --exclude ios/Podfile.lock \
  --exclude ios/.symlinks/ \
  --exclude macos/Flutter/ephemeral/ \
  "$PROJECT_ROOT/" "$SIM_COPY/"

# Regenerate iOS Flutter paths for this machine (avoids broken Podfile if the repo
# had Windows FLUTTER_ROOT in Generated.xcconfig).
rm -f "$SIM_COPY/ios/Flutter/Generated.xcconfig" \
  "$SIM_COPY/ios/Flutter/flutter_export_environment.sh"

xcrun simctl boot "$DEVICE_ID" 2>/dev/null || true
open -a Simulator 2>/dev/null || true

cd "$SIM_COPY"
flutter pub get
( cd ios && pod install )

# Drop stale .app; otherwise a failed or partial xcode run can leave an old
# build/ios/iphonesimulator/Runner.app and it looks "installed" but not current.
echo "Wiping previous iOS build output (build/ios) for a fresh binary..."
rm -rf "$SIM_COPY/build/ios"

echo "Building for simulator (no pipe — avoids stuck logs)..."
flutter build ios --simulator --debug

echo "Installing on $DEVICE_ID ..."
xcrun simctl uninstall "$DEVICE_ID" "$BUNDLE_ID" 2>/dev/null || true
xcrun simctl install "$DEVICE_ID" "$APP"

echo "Launching $BUNDLE_ID ..."
xcrun simctl launch "$DEVICE_ID" "$BUNDLE_ID"
echo "Done. Bring Simulator to front. For debugger + hot reload: flutter attach -d $DEVICE_ID"
