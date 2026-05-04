# Launches the second AVD (typically serial emulator-5556) with settings that avoid
# adb "offline" + black screen when running two emulators on Windows.
# Close any broken Small_Phone window first, then run this after the first emulator is fully booted.

$ErrorActionPreference = "Stop"
$sdk = Join-Path $env:LOCALAPPDATA "Android\Sdk"
$emu = Join-Path $sdk "emulator\emulator.exe"
$adb = Join-Path $sdk "platform-tools\adb.exe"

if (-not (Test-Path $emu)) { throw "Emulator not found: $emu" }

& $adb kill-server 2>$null
Start-Sleep -Seconds 1
& $adb start-server | Out-Null

$args = @(
    "-avd", "Small_Phone",
    "-no-snapshot-load",
    "-gpu", "swiftshader_indirect",
    "-no-boot-anim"
)
Start-Process -FilePath $emu -ArgumentList $args -WindowStyle Normal
Write-Host "Started Small_Phone. When boot finishes, run: $adb devices -l"
Write-Host "Target device is usually emulator-5556 if emulator-5554 is already running."
