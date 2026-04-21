#!/usr/bin/env bash
# Run homeowner app on iPhone 15 (iOS 17.2) simulator with a clean Xcode build.
# Uses a local copy under $HOME/Developer to avoid slow signing prep on network volumes.
set -euo pipefail

export DEVELOPER_DIR="${DEVELOPER_DIR:-$HOME/Applications/Xcode.app/Contents/Developer}"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8

# Default: iPhone 15 @ iOS 17.2 from `xcrun simctl list devices available`
DEVICE_ID="${1:-E6BB3D85-9401-4D54-8F6B-BBBE6A9F063E}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SIM_COPY="${HOME}/Developer/homeowner-app-sim"

echo "Stopping stray Flutter/Xcode builds (fixes 'concurrent builds' errors)..."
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
  --exclude ios/Pods/ \
  --exclude ios/Podfile.lock \
  --exclude ios/.symlinks/ \
  --exclude macos/Flutter/ephemeral/ \
  "$PROJECT_ROOT/" "$SIM_COPY/"

xcrun simctl boot "$DEVICE_ID" 2>/dev/null || true
open -a Simulator 2>/dev/null || true

cd "$SIM_COPY"
flutter pub get
( cd ios && pod install )
flutter run -d "$DEVICE_ID"
