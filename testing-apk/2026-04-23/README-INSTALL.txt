INSTALL — use the .apk for your device (do not rename a .zip to .apk; install the .apk file)

Git commit: 9bee4c2
Built: flutter build apk --release --split-per-abi (see SHA256-checksums.txt)

FOR MOST REAL PHONES (64-bit ARM) — use this build first:
  homeowner-app-arm64-v8a-2026-04-23.apk  (~57 MB)
  Same as a single-ABI release for arm64.

Alternatives (same app, different CPU):
  Older 32-bit phones:  homeowner-app-armeabi-v7a-2026-04-23.apk
  Emulator / x86:       homeowner-app-x86_64-2026-04-23.apk

If install fails or shows invalid:
  - Copy via USB; confirm file size on phone matches PC (~57 MB for arm64).
  - Verify SHA256 in SHA256-checksums.txt
  - Uninstall any existing app.getestimates.hw, then install again.
  - Settings > Apps > Special access > Install unknown apps — allow your Files app.

Package: app.getestimates.hw
