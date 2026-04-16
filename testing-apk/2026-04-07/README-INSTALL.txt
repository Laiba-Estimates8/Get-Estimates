INSTALL — use ONE .apk (do not rename .zip to .apk; install the extracted .apk file)

FOR MOST REAL PHONES (64-bit ARM) — use this build first:
  homeowner-app-ARM64-only-release-2026-04-07.apk  (~63 MB)
  Built with: flutter build apk --release --target-platform android-arm64
  (Fresh arm64-only package; use if the universal/fat APK showed "invalid".)

Alternatives (same app, different packaging):
  homeowner-app-arm64-v8a-2026-04-07.apk — from split-per-ABI build (also arm64).
  homeowner-app-UNIVERSAL-all-ABIs-2026-04-07.apk — fat APK (~99 MB); retry only if you need all CPU types.

Other CPUs:
  Older 32-bit phones:  homeowner-app-armeabi-v7a-2026-04-07.apk
  Emulator / x86:      homeowner-app-x86_64-2026-04-07.apk

Smallest share package (ARM64 + this readme + checksums):
  homeowner-app-ARM64-install-kit-2026-04-07.zip  (~52 MB)

Full multi-ABI bundle (older):
  homeowner-app-release-bundle-2026-04-07.zip — includes universal + splits; prefer the ARM64-only .apk above.

If install still says invalid:
  - Copy via USB; confirm file size on phone matches PC (~63 MB for ARM64-only).
  - Verify SHA256: see SHA256-checksums.txt
  - Uninstall any existing app.getestimates.hw, then install again.
  - Settings > Apps > Special access > Install unknown apps — allow your Files app.

Package: app.getestimates.hw
