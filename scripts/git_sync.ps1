# Sync Get Estimates repo on Windows after pulling from GitHub.
# Usage: .\scripts\git_sync.ps1
# Optional: .\scripts\git_sync.ps1 -Push -Message "your commit message"

param(
    [switch]$Push,
    [string]$Message = ""
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

Write-Host "==> Fetching origin/main..."
git fetch origin main

$status = git status --porcelain
if ($status) {
    Write-Host "==> Stashing local changes..."
    git stash push -u -m "autostash before sync $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
    $Stashed = $true
} else {
    $Stashed = $false
}

Write-Host "==> Pulling with rebase..."
git pull --rebase origin main

if ($Stashed) {
    Write-Host "==> Restoring stash..."
    git stash pop
}

Write-Host "==> flutter pub get (homeowner-app)..."
Push-Location "$Root\apps\homeowner-app"
flutter pub get
Pop-Location

if ($Push) {
    if (-not $Message) {
        throw "Pass -Message when using -Push."
    }
    git add -A
    git status
    git commit -m $Message
    git push origin main
}

Write-Host "Done. Working tree:"
git status --short
