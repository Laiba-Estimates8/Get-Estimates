# Run from any directory. Produces: testing-apk/<date>/ with split APKs, README, SHA256.
# If `flutter build` fails with ('...' is not recognized) on Windows, your Flutter or user
# path has spaces — set $FlutterCmd to a short path, e.g. after: subst S: "C:\Users\YourName"
param(
  [string] $Date = (Get-Date -Format "yyyy-MM-dd")
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$app = Join-Path $root "apps\homeowner-app"
$out = Join-Path $root "testing-apk\$Date"
# Optional: $env:FLUTTER_CMD = "S:\flutter\bin\flutter.bat" after: subst S: "C:\Users\You"
$flutter = if ($env:FLUTTER_CMD) { $env:FLUTTER_CMD } else { "flutter" }

New-Item -ItemType Directory -Path $out -Force | Out-Null
Push-Location $app
try {
  & $flutter "build" "apk" "--release" "--split-per-abi"
} finally {
  Pop-Location
}

$src = Join-Path $app "build\app\outputs\flutter-apk"
$maps = @(
  @{ s = "app-arm64-v8a-release.apk";    d = "homeowner-app-arm64-v8a-$Date.apk" },
  @{ s = "app-armeabi-v7a-release.apk";  d = "homeowner-app-armeabi-v7a-$Date.apk" },
  @{ s = "app-x86_64-release.apk";      d = "homeowner-app-x86_64-$Date.apk" }
)
foreach ($m in $maps) { Copy-Item (Join-Path $src $m.s) (Join-Path $out $m.d) -Force }

$rev = (git -C $root rev-parse --short HEAD 2>$null)
if (-not $rev) { $rev = "unknown" }
$mbArm64 = [math]::Round((Get-Item (Join-Path $out $maps[0].d)).Length / 1MB, 1)
@(
  "INSTALL — use the .apk for your device (do not rename a .zip to .apk; install the .apk file)"
  ""
  "Git commit: $rev"
  "Built: flutter build apk --release --split-per-abi (see SHA256-checksums.txt)"
  ""
  "Full folder path:"
  "  $out"
  ""
  "FOR MOST REAL PHONES (64-bit ARM) — use this build first:"
  "  $($maps[0].d)  (~$mbArm64 MB)"
  ""
  "Alternatives (same app, different CPU):"
  "  Older 32-bit phones:  $($maps[1].d)"
  "  Emulator / x86:       $($maps[2].d)"
  ""
  "If install fails:"
  "  - Confirm file size on phone matches PC"
  "  - Verify SHA256 in SHA256-checksums.txt"
  "  - Uninstall existing app.getestimates.hw, then install again"
  ""
  "Package: app.getestimates.hw"
) -join "`r`n" | Set-Content -Path (Join-Path $out "README-INSTALL.txt") -Encoding utf8

$sumLines = foreach ($m in $maps) {
  $h = (Get-FileHash (Join-Path $out $m.d) -Algorithm SHA256).Hash
  "$h  $($m.d)"
}
$sumLines -join "`r`n" + "`r`n" | Set-Content (Join-Path $out "SHA256-checksums.txt") -Encoding utf8
Write-Host "Exported to: $out"
