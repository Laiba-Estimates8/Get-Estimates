# Lossless Base64 export of assets/images/hero.png (PNG bytes unchanged).
# Run from repo:  powershell -File apps/homeowner-app/tool/export_hero_png_base64.ps1
# Output:         apps/homeowner-app/tool/hero.png.base64.txt  (not committed; see .gitignore)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$pngPath = Join-Path $root "assets\images\hero.png"
if (-not (Test-Path -LiteralPath $pngPath)) {
  Write-Error "Missing $pngPath - copy your hero.png there first."
}
$bytes = [System.IO.File]::ReadAllBytes($pngPath)
$base64 = [Convert]::ToBase64String($bytes)
$outPath = Join-Path $PSScriptRoot "hero.png.base64.txt"
[System.IO.File]::WriteAllText($outPath, $base64, [System.Text.UTF8Encoding]::new($false))
Write-Host "OK: $($bytes.Length) bytes PNG; $($base64.Length) base64 chars; $outPath"
