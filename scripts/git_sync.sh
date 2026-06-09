#!/usr/bin/env bash
# Sync Get Estimates repo on macOS before push / after pull.
# Usage:
#   ./scripts/git_sync.sh          # pull latest
#   ./scripts/git_sync.sh push "commit message"   # commit + push
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

PBXPROJ="$ROOT/apps/homeowner-app/ios/Runner.xcodeproj/project.pbxproj"
if [[ -f "$PBXPROJ" ]] && grep -q 'SafiUllah/Desktop' "$PBXPROJ" 2>/dev/null; then
  echo "==> Fixing GoogleService-Info.plist path in Xcode project..."
  sed -i '' 's|path = "../../../../../../../Users/SafiUllah/Desktop/GoogleService-Info.plist"|path = "GoogleService-Info.plist"|g' "$PBXPROJ"
fi

echo "==> Fetching origin/main..."
git fetch origin main

if [[ -n "$(git status --porcelain)" ]]; then
  echo "==> Stashing local changes..."
  git stash push -u -m "autostash before sync $(date '+%Y-%m-%d %H:%M')"
  STASHED=1
else
  STASHED=0
fi

echo "==> Pulling with rebase..."
git pull --rebase origin main

if [[ "$STASHED" -eq 1 ]]; then
  echo "==> Restoring stash..."
  git stash pop || true
fi

echo "==> flutter pub get (homeowner-app)..."
(cd "$ROOT/apps/homeowner-app" && flutter pub get)

if [[ -d "$ROOT/apps/homeowner-app/ios" ]]; then
  echo "==> pod install (homeowner-app/ios)..."
  (cd "$ROOT/apps/homeowner-app/ios" && pod install)
fi

if [[ "${1:-}" == "push" ]]; then
  MSG="${2:-}"
  if [[ -z "$MSG" ]]; then
    echo "Usage: $0 push \"commit message\"" >&2
    exit 1
  fi
  git add -A
  git status
  git commit -m "$MSG"
  git push origin main
fi

echo "Done. Working tree:"
git status --short
