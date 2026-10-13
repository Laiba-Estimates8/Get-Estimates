<#
.SYNOPSIS
  Builds homeowner Flutter artifacts and copies installables into:
    releases/<pubspec-version>/android/
    releases/<pubspec-version>/ios/

.PARAMETER Android
  Run flutter build apk --release and copy app-release.apk (fat APK), unless -SplitApk is used.

.PARAMETER SplitApk
  With -Android: run flutter build apk --release --split-per-abi and copy app-*-release.apk
  (per-ABI APKs: smaller downloads than a single universal APK).

.PARAMETER Ios
  Run flutter build ipa --release and copy the newest .ipa (macOS + signing required).

.PARAMETER All
  Run Android build; on macOS also run iOS IPA build. On Windows, iOS is skipped with a message.
#>
param(
  [switch]$Android,
  [switch]$SplitApk,
  [switch]$Ios,
  [switch]$All
)

$ErrorActionPreference = 'Stop'

# Dart native-asset hooks can fail when the pub cache lives under a path with spaces
# (e.g. C:\Users\First Last\...). Use a space-free PUB_CACHE on the repo drive.
$onWindows = $env:OS -match 'Windows' -or ($PSVersionTable.PSVersion.Major -ge 6 -and $IsWindows)
if ($onWindows -and -not $env:PUB_CACHE) {
  if ($env:USERPROFILE -match '\s') {
    $driveRoot = (Get-Item (Join-Path $PSScriptRoot '..')).PSDrive.Root
    $env:PUB_CACHE = Join-Path $driveRoot '.flutter_pub_cache'
    New-Item -ItemType Directory -Force -Path $env:PUB_CACHE | Out-Null
    Write-Host "PUB_CACHE (space-free): $($env:PUB_CACHE)" -ForegroundColor DarkGray
  }
}

if (-not $Android -and -not $SplitApk -and -not $Ios -and -not $All) {
  Write-Host 'Usage: ./export_homeowner_release.ps1 -Android | -SplitApk -Android | -Ios | -All' -ForegroundColor Yellow
  exit 1
}

# -SplitApk implies an Android build.
$doAndroid = $Android -or $All -or $SplitApk
$doIos = $Ios -or $All

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$AppDir = Join-Path $RepoRoot 'apps\homeowner-app'
$PubspecPath = Join-Path $AppDir 'pubspec.yaml'

if (-not (Test-Path $PubspecPath)) {
  throw "pubspec not found: $PubspecPath"
}

$versionLine = Select-String -Path $PubspecPath -Pattern '^\s*version:\s*(.+)\s*$' | Select-Object -First 1
if (-not $versionLine) {
  throw 'Could not parse version: from pubspec.yaml'
}
$Version = $versionLine.Matches.Groups[1].Value.Trim()
if ([string]::IsNullOrWhiteSpace($Version)) {
  throw 'Empty version in pubspec.yaml'
}

$ReleaseRoot = Join-Path $RepoRoot 'releases'
$VersionDir = Join-Path $ReleaseRoot $Version
$AndroidDir = Join-Path $VersionDir 'android'
$IosDir = Join-Path $VersionDir 'ios'

New-Item -ItemType Directory -Force -Path $AndroidDir | Out-Null
New-Item -ItemType Directory -Force -Path $IosDir | Out-Null

Write-Host "Release folder: $VersionDir" -ForegroundColor Cyan

Push-Location $AppDir
try {
  if ($doAndroid) {
    if ($SplitApk) {
      Write-Host 'Building Android split APKs (release, --split-per-abi)...' -ForegroundColor Cyan
      flutter build apk --release --split-per-abi
      if ($LASTEXITCODE -ne 0) { throw "Flutter split APK build failed ($LASTEXITCODE); no artifacts exported." }
      $outDir = Join-Path (Get-Location) 'build\app\outputs\flutter-apk'
      if (-not (Test-Path $outDir)) {
        throw "APK output folder not found: $outDir"
      }
      $apks = foreach ($abi in @('armeabi-v7a', 'arm64-v8a', 'x86_64')) {
        $path = Join-Path $outDir "app-$abi-release.apk"
        & (Join-Path $PSScriptRoot 'verify_homeowner_android_apk.ps1') -Apk $path -Version $Version -Abis @($abi) -SplitPerAbi
        Get-Item -LiteralPath $path
      }
      foreach ($a in $apks) {
        $dest = Join-Path $AndroidDir $a.Name
        Copy-Item -Path $a.FullName -Destination $dest -Force
        Write-Host "Copied: $dest" -ForegroundColor Green
      }
    }
    else {
      Write-Host 'Building Android APK (release)...' -ForegroundColor Cyan
      flutter build apk --release
      if ($LASTEXITCODE -ne 0) { throw "Flutter APK build failed ($LASTEXITCODE); no artifacts exported." }
      $apk = Join-Path (Get-Location) 'build\app\outputs\flutter-apk\app-release.apk'
      if (-not (Test-Path $apk)) {
        throw "APK not found at $apk"
      }
      & (Join-Path $PSScriptRoot 'verify_homeowner_android_apk.ps1') -Apk $apk -Version $Version
      $dest = Join-Path $AndroidDir 'app-release.apk'
      Copy-Item -Path $apk -Destination $dest -Force
      Write-Host "Copied: $dest" -ForegroundColor Green
    }
  }

  if ($doIos) {
    $onWindows = $null -ne $env:WINDIR
    if ($onWindows) {
      Write-Host 'Skipping iOS IPA on Windows: run scripts/export_homeowner_release.ps1 -Ios on macOS (Xcode signing), or copy the .ipa into releases/<version>/ios/.' -ForegroundColor Yellow
    }
    else {
      Write-Host 'Building iOS IPA (release)...' -ForegroundColor Cyan
      flutter build ipa --release
      if ($LASTEXITCODE -ne 0) { throw "Flutter IPA build failed ($LASTEXITCODE); no artifacts exported." }
      $ipaDir = Join-Path (Get-Location) 'build\ios\ipa'
      if (-not (Test-Path $ipaDir)) {
        throw "IPA output folder not found: $ipaDir"
      }
      $ipa = Get-ChildItem -Path $ipaDir -Filter '*.ipa' -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
      if (-not $ipa) {
        throw "No .ipa found under $ipaDir"
      }
      Copy-Item -Path $ipa.FullName -Destination (Join-Path $IosDir $ipa.Name) -Force
      Write-Host "Copied: $(Join-Path $IosDir $ipa.Name)" -ForegroundColor Green
    }
  }
}
finally {
  Pop-Location
}
