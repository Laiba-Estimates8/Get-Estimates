#!/bin/sh

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
APP_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)"
REPO_ROOT="${CI_PRIMARY_REPOSITORY_PATH:-$(CDPATH= cd -- "$SCRIPT_DIR/../../../.." && pwd)}"
FLUTTER_DIR="$HOME/flutter"

echo "Repository root: $REPO_ROOT"
echo "App directory: $APP_DIR"

FLUTTER_REVISION="$(sed -n 's/^[[:space:]]*revision: "\(.*\)"/\1/p' "$APP_DIR/.metadata" | head -n 1)"
FLUTTER_CHANNEL="$(sed -n 's/^[[:space:]]*channel: "\(.*\)"/\1/p' "$APP_DIR/.metadata" | head -n 1)"

if [ -z "$FLUTTER_CHANNEL" ]; then
  FLUTTER_CHANNEL="stable"
fi

if [ -z "$FLUTTER_REVISION" ]; then
  echo "Unable to resolve Flutter revision from $APP_DIR/.metadata"
  exit 1
fi

echo "Installing Flutter channel=$FLUTTER_CHANNEL revision=$FLUTTER_REVISION"
rm -rf "$FLUTTER_DIR"
git clone --filter=blob:none --branch "$FLUTTER_CHANNEL" https://github.com/flutter/flutter.git "$FLUTTER_DIR"
(
  cd "$FLUTTER_DIR"
  git fetch --depth 1 origin "$FLUTTER_REVISION"
  git checkout "$FLUTTER_REVISION"
)

export PATH="$FLUTTER_DIR/bin:$PATH"
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
export COCOAPODS_DISABLE_STATS=true

flutter --version
flutter config --no-analytics
flutter precache --ios

cd "$APP_DIR"

rm -f ios/Flutter/Generated.xcconfig
rm -f ios/Flutter/flutter_export_environment.sh
rm -f ios/Flutter/ephemeral/flutter_native_integration.env

flutter pub get
flutter build ios --config-only --release

if [ ! -f ios/Flutter/Generated.xcconfig ]; then
  echo "Missing ios/Flutter/Generated.xcconfig after flutter build ios --config-only"
  exit 1
fi

cd ios
pod install
chmod -R +x Pods/Target\ Support\ Files/
