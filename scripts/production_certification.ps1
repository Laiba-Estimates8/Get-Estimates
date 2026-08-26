[CmdletBinding()]
param(
  [switch]$SkipRateLimiterBindingCheck
)

$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot

function Assert-FileContains([string]$Path, [string]$Pattern, [string]$Message) {
  $fullPath = Join-Path $repo $Path
  if (-not (Test-Path -LiteralPath $fullPath)) {
    throw "Missing required file: $Path"
  }
  if (-not (Select-String -LiteralPath $fullPath -Pattern $Pattern -SimpleMatch -Quiet)) {
    throw $Message
  }
}

function Assert-NoTrackedCredentialStores {
  $tracked = & git -c safe.directory=C:/Users/laiba/OneDrive/Desktop/Get-Estimates `
    -C $repo ls-files
  if ($LASTEXITCODE -ne 0) {
    throw "Unable to inspect tracked repository files."
  }

  $unsafe = @(
    $tracked | Where-Object {
      $_ -match '(^|/)\.gcloud(/|$)' -or
      $_ -match '(^|/)(adc\.json|access_tokens\.db|credentials\.db)$' -or
      $_ -match '(^|/)key\.properties$' -or
      $_ -match '\.(jks|keystore|p8|p12)$'
    }
  )
  if ($unsafe.Count -gt 0) {
    throw "Tracked credential stores detected: $($unsafe -join ', ')"
  }
}

Assert-NoTrackedCredentialStores

Assert-FileContains "firestore.rules" "allow read, write: if false" "Firestore default deny rule is missing."
Assert-FileContains "storage.rules" "allow read, write: if false" "Storage default deny rule is missing."
Assert-FileContains "backend/firebase/functions/.env.example" "ENABLE_OTP_REVIEW_TEST_LOGIN=false" "OTP review login is not explicitly disabled by default."
Assert-FileContains ".github/workflows/production-readiness.yml" "gitleaks/gitleaks-action" "CI secret scanning is not configured."
Assert-FileContains ".github/workflows/production-readiness.yml" "Cloudflare Worker security checks" "Worker security checks are not part of CI."
Assert-FileContains "apps/homeowner-app/cloudflare-whatchimp-bot/wrangler.toml" 'REQUIRE_DURABLE_RATE_LIMITER = "true"' "Production Worker is not configured to require durable rate limiting."

if (-not $SkipRateLimiterBindingCheck) {
  $wranglerPath = Join-Path $repo "apps/homeowner-app/cloudflare-whatchimp-bot/wrangler.toml"
  $wrangler = Get-Content -Raw -LiteralPath $wranglerPath
  if ($wrangler -notmatch '(?m)^\[\[ratelimits\]\]') {
    throw "Production Worker has no active [[ratelimits]] binding. Configure it before deployment."
  }
  if ($wrangler -match 'replace-with-cloudflare-rate-limit-namespace-id') {
    throw "Production Worker still contains the placeholder rate-limit namespace ID."
  }
}

Write-Output "Production certification static gate passed."
