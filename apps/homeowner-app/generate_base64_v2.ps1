Add-Type -AssemblyName System.Drawing

$sourcePath = "C:\Users\Laptop Solutions\Downloads\33bb9e8acc1df96a0c217d36a067e933.jpg"

if (-Not (Test-Path $sourcePath)) {
    Write-Host "File not found: $sourcePath"
    exit 1
}

$img = [System.Drawing.Image]::FromFile($sourcePath)
$ratio = $img.Width / $img.Height
$newWidth = 600
$newHeight = [int]($newWidth / $ratio)

$bmp = New-Object System.Drawing.Bitmap($img, $newWidth, $newHeight)
$ms = New-Object System.IO.MemoryStream
$bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Jpeg)

$bytes = $ms.ToArray()
$base64 = [Convert]::ToBase64String($bytes)

Write-Host "Base64 length: $($base64.Length)"

$dartContent = "const String homeOwnerHeroBgBase64 = `"$base64`";"
Set-Content -Path "E:\Get Estimates\APP\apps\homeowner-app\lib\presentation\pages\roles\home_owner_hero_bg_base64.dart" -Value $dartContent

$img.Dispose()
$bmp.Dispose()
$ms.Dispose()

Write-Host "Base64 generation complete and saved."