param(
  [switch]$SkipAnalyze,
  [switch]$Strict
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Get-Location).Path
$appRoot = Join-Path $repoRoot 'apps/homeowner-app'

if (-not (Test-Path (Join-Path $appRoot 'pubspec.yaml'))) {
  Write-Error 'Run this script from the repo root, for example: E:\Get-Estimates'
}

foreach ($tool in @('rg', 'flutter')) {
  if ($SkipAnalyze -and $tool -eq 'flutter') {
    continue
  }
  if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
    Write-Error "Required tool '$tool' was not found on PATH."
  }
}

$script:failed = $false
$script:hadViolations = $false

function Invoke-NoMatchCheck {
  param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$Pattern,
    [Parameter(Mandatory = $true)][string[]]$Paths,
    [string[]]$Globs = @('*.dart')
  )

  Write-Host ""
  Write-Host "==> $Name"

  $args = @('-n')
  foreach ($glob in $Globs) {
    $args += @('--glob', $glob)
  }
  $args += $Pattern
  $args += $Paths

  & rg @args
  $exitCode = $LASTEXITCODE

  if ($exitCode -eq 1) {
    Write-Host "PASS: no matches"
    return
  }

  if ($exitCode -eq 0) {
    $script:hadViolations = $true
    if ($Strict) {
      Write-Host "FAIL: forbidden matches found"
      $script:failed = $true
    } else {
      Write-Host "WARN: forbidden matches found"
    }
    return
  }

  Write-Host "ERROR: rg exited with code $exitCode"
  $script:failed = $true
}

Invoke-NoMatchCheck `
  -Name 'Legacy import gates' `
  -Pattern 'package:app/(presentation|data|screens|core/auth|core/home_owner)/' `
  -Paths @('apps/homeowner-app/lib', 'apps/homeowner-app/test')

Invoke-NoMatchCheck `
  -Name 'Router must not import legacy layers' `
  -Pattern 'package:app/(data|presentation|screens)/' `
  -Paths @('apps/homeowner-app/lib/app/router/app_router.dart')

Invoke-NoMatchCheck `
  -Name 'core/** must not import features/**' `
  -Pattern 'package:app/features/' `
  -Paths @('apps/homeowner-app/lib/core')

Invoke-NoMatchCheck `
  -Name 'shared/** must not import features/**' `
  -Pattern 'package:app/features/' `
  -Paths @('apps/homeowner-app/lib/shared')

Invoke-NoMatchCheck `
  -Name 'Feature domain/application dependency boundaries' `
  -Pattern '(package:app/features/[^''";]+/(data|presentation)/|package:app/core/|package:(flutter|flutter_bloc|bloc|dio|http)/|cloud_firestore|cloud_functions|firebase_|firebase_auth|firebase_storage|shared_preferences|sqflite)' `
  -Paths @('apps/homeowner-app/lib/features') `
  -Globs @('**/domain/**/*.dart', '**/application/**/*.dart')

Invoke-NoMatchCheck `
  -Name 'Feature data layers must not import presentation' `
  -Pattern 'package:app/(features/[^''";]+/presentation|shared/(widgets|presentation))/' `
  -Paths @('apps/homeowner-app/lib/features') `
  -Globs @('**/data/**/*.dart')

Invoke-NoMatchCheck `
  -Name 'Feature presentation must not import Firebase or core infrastructure' `
  -Pattern '(package:app/core/(database|images|network|persistence|services|storage|sync)/|package:(cloud_firestore|cloud_functions|firebase_auth|firebase_storage|shared_preferences)/|firebase_)' `
  -Paths @('apps/homeowner-app/lib/features') `
  -Globs @('**/presentation/**/*.dart')

if (-not $SkipAnalyze) {
  Write-Host ""
  Write-Host '==> flutter analyze'
  Push-Location $appRoot
  try {
    & flutter analyze
    if ($LASTEXITCODE -ne 0) {
      $script:failed = $true
    }
  } finally {
    Pop-Location
  }
}

Write-Host ""
if ($script:failed) {
  Write-Host 'Homeowner architecture verification failed.'
  exit 1
}

if ($script:hadViolations) {
  Write-Host 'Homeowner architecture verification completed with warnings. Re-run with -Strict to fail on boundary violations.'
} else {
  Write-Host 'Homeowner architecture verification passed.'
}
