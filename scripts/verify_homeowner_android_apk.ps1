<#
.SYNOPSIS
  Rejects incomplete, incorrectly versioned or unsigned Homeowner release APKs.
  This artifact gate does not replace device startup or Play split testing.
#>
param(
  [Parameter(Mandatory)][string]$Apk,
  [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+\+\d+$')][string]$Version,
  [string[]]$Abis = @('armeabi-v7a', 'arm64-v8a', 'x86_64'),
  [switch]$SplitPerAbi,
  [string]$AndroidSdk
)
$ErrorActionPreference = 'Stop'
$apkPath = (Resolve-Path -LiteralPath $Apk).Path
if (-not $AndroidSdk) {
  $localProperties = Join-Path $PSScriptRoot '../apps/homeowner-app/android/local.properties'
  if (Test-Path -LiteralPath $localProperties) {
    $sdkLine = Select-String -LiteralPath $localProperties -Pattern '^sdk\.dir=(.+)$' | Select-Object -First 1
    if ($sdkLine) { $AndroidSdk = $sdkLine.Matches.Groups[1].Value.Replace('\\', '\').Replace('\:', ':') }
  }
}
if (-not $AndroidSdk) { $AndroidSdk = $env:ANDROID_HOME }
if (-not $AndroidSdk) { $AndroidSdk = $env:ANDROID_SDK_ROOT }
if (-not $AndroidSdk -and $env:LOCALAPPDATA) {
  $AndroidSdk = Join-Path $env:LOCALAPPDATA 'Android/Sdk'
}
$exeSuffix = if ($env:OS -eq 'Windows_NT') { '.exe' } else { '' }
$signerName = if ($env:OS -eq 'Windows_NT') { 'apksigner.bat' } else { 'apksigner' }
$buildTools = Get-ChildItem -LiteralPath (Join-Path $AndroidSdk 'build-tools') -Directory |
  Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
  Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $buildTools) { throw 'Android SDK build-tools are required for artifact verification.' }
$badging = & (Join-Path $buildTools.FullName "aapt$exeSuffix") dump badging $apkPath
if ($LASTEXITCODE -ne 0) { throw "Cannot inspect APK: $apkPath" }
$versionName, $versionCode = $Version.Split('+')
if ($SplitPerAbi) {
  $abiCodes = @{ 'armeabi-v7a' = 1; 'arm64-v8a' = 2; 'x86_64' = 4 }
  if ($Abis.Count -ne 1 -or -not $abiCodes.ContainsKey($Abis[0])) {
    throw 'Split APK verification requires exactly one supported ABI.'
  }
  # Flutter assigns distinct version codes to standalone per-ABI APKs.
  $versionCode = $abiCodes[$Abis[0]] * 1000 + [int]$versionCode
}
$packageLine = $badging | Where-Object { $_ -match '^package:' }
if ($packageLine -notmatch "name='app.getestimates.hw'" -or
    $packageLine -notmatch "versionCode='$versionCode'" -or
    $packageLine -notmatch ("versionName='" + [regex]::Escape($versionName) + "'")) {
  throw "Wrong Homeowner package/version. Expected $Version; got $packageLine"
}
if ($badging -match '^application-debuggable') { throw 'Debug APK cannot be exported as a release.' }
$manifest = & (Join-Path $buildTools.FullName "aapt$exeSuffix") dump xmltree $apkPath AndroidManifest.xml
if ($LASTEXITCODE -ne 0 -or ($manifest -join "`n") -notmatch 'extractNativeLibs.*=\(type 0x12\)0xffffffff') {
  throw 'Release must enable install-time native-library extraction.'
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead($apkPath)
try {
  foreach ($abi in $Abis) {
    foreach ($library in @('libflutter.so', 'libapp.so')) {
      $entry = $zip.GetEntry("lib/$abi/$library")
      if (-not $entry -or $entry.Length -eq 0) { throw "Missing/empty lib/$abi/$library" }
      $stream = $entry.Open()
      try {
        $magic = New-Object byte[] 4
        if ($stream.Read($magic, 0, 4) -ne 4 -or [BitConverter]::ToString($magic) -ne '7F-45-4C-46') {
          throw "Invalid ELF: $($entry.FullName)"
        }
      } finally { $stream.Dispose() }
    }
  }
} finally { $zip.Dispose() }
& (Join-Path $buildTools.FullName $signerName) verify $apkPath
if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }
Write-Host "Verified Homeowner $Version ($($Abis -join ', ')): engine, Dart AOT, extraction and signature."
