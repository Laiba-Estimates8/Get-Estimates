# Run from any machine: paths are relative to this script (apps/homeowner-app).
Add-Type -AssemblyName System.Drawing

$root = $PSScriptRoot
$path = Join-Path $root "assets\images\home_owner_hero_bg.jpg"
$outPath = Join-Path $root "lib\presentation\pages\roles\home_owner_hero_bg_base64.dart"

if (-Not (Test-Path $path)) {
    Write-Host "File not found: $path"
    exit 1
}

$img = [System.Drawing.Image]::FromFile($path)
$ratio = $img.Width / $img.Height
$newWidth = 600
$newHeight = [int]($newWidth / $ratio)

$bmp = New-Object System.Drawing.Bitmap($img, $newWidth, $newHeight)
$ms = New-Object System.IO.MemoryStream
$bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Jpeg)

$bytes = $ms.ToArray()
$base64 = [Convert]::ToBase64String($bytes)

$dartContent = "const String homeOwnerHeroBgBase64 = `"$base64`";"
Set-Content -Path $outPath -Value $dartContent

$img.Dispose()
$bmp.Dispose()
$ms.Dispose()

Write-Host "Base64 generation complete: $outPath"
