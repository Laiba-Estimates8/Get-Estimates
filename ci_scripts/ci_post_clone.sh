#!/bin/sh

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)"
APP_SCRIPT="$REPO_ROOT/apps/homeowner-app/ios/ci_scripts/ci_post_clone.sh"

if [ ! -x "$APP_SCRIPT" ]; then
  echo "Expected homeowner Xcode Cloud script at $APP_SCRIPT"
  exit 1
fi

exec "$APP_SCRIPT"
