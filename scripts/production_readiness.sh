#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

mode="${1:-full}"
if [[ "$mode" != "full" && "$mode" != "static" ]]; then
  echo "Usage: $0 [full|static]" >&2
  exit 2
fi

failures=0

run() {
  local label="$1"
  shift
  printf '\n==> %s\n' "$label"
  if "$@"; then
    printf 'PASS: %s\n' "$label"
  else
    printf 'FAIL: %s\n' "$label" >&2
    failures=$((failures + 1))
  fi
}

check_no_tracked_secrets() {
  local matches
  matches="$(git ls-files | while IFS= read -r path; do
    [[ -e "$path" ]] || continue
    if [[ "$path" =~ (^|/)(\.gcloud(/|$)|\.env($|\.)|key\.properties$|.*\.(jks|keystore|p8|p12)$|service[-_]?account.*\.json$|adc\.json$|access_tokens\.db$|credentials\.db$) ]] &&
       [[ ! "$path" =~ (^|/)\.env\.example$ ]] &&
       [[ ! "$path" =~ serviceAccount\.example\.json$ ]]; then
      echo "$path"
    fi
  done)"
  if [[ -n "$matches" ]]; then
    echo "Tracked secret-like files:" >&2
    echo "$matches" >&2
    return 1
  fi
}

check_android_store_signing_gate() {
  grep -q 'store release bundles require android/key.properties' \
    apps/homeowner-app/android/app/build.gradle.kts
}

check_ios_privacy_manifest() {
  test -f apps/homeowner-app/ios/Runner/PrivacyInfo.xcprivacy &&
    grep -q 'PrivacyInfo.xcprivacy in Resources' \
      apps/homeowner-app/ios/Runner.xcodeproj/project.pbxproj
}

check_native_app_identity() {
  grep -q 'applicationId = "app.getestimates.hw"' \
    apps/homeowner-app/android/app/build.gradle.kts &&
    grep -q '"package_name": "app.getestimates.hw"' \
      apps/homeowner-app/android/app/google-services.json &&
    grep -q '"mobilesdk_app_id": "1:420021739984:android:3b4e1d313e1181871a99d5"' \
      apps/homeowner-app/android/app/google-services.json &&
    grep -q "appId: '1:420021739984:android:3b4e1d313e1181871a99d5'" \
      apps/homeowner-app/lib/firebase_options.dart &&
    grep -q 'PRODUCT_BUNDLE_IDENTIFIER = app.getestimates.hw;' \
      apps/homeowner-app/ios/Runner.xcodeproj/project.pbxproj &&
    grep -A1 '<key>BUNDLE_ID</key>' \
      apps/homeowner-app/ios/Runner/GoogleService-Info.plist |
      grep -q '<string>app.getestimates.hw</string>'
}

check_release_policy_artifacts() {
  grep -q '^version: 1.5.2+38$' apps/homeowner-app/pubspec.yaml &&
    grep -q 'request account deletion' apps/homeowner-app/PRIVACY_POLICY.md &&
    test -f docs/production/homeowner-release-readiness.md &&
    test -f docs/production/homeowner-production-qa-matrix.md &&
    test -f docs/production/homeowner-final-audit-report.md &&
    test -f docs/production/homeowner-store-submission-pack.md
}

check_production_certification_static() {
  local worker_config="apps/homeowner-app/cloudflare-whatchimp-bot/wrangler.toml.example"
  grep -q 'allow read, write: if false' firestore.rules &&
    grep -q 'allow read, write: if false' storage.rules &&
    grep -q '^ENABLE_OTP_REVIEW_TEST_LOGIN=false$' backend/firebase/functions/.env.example &&
    grep -q 'gitleaks/gitleaks-action' .github/workflows/production-readiness.yml &&
    grep -q 'REQUIRE_DURABLE_RATE_LIMITER = "true"' "$worker_config" &&
    grep -q '^\[\[ratelimits\]\]' "$worker_config" &&
    ! grep -q 'replace-with-cloudflare-rate-limit-namespace-id' "$worker_config"
}

run "No tracked credentials or signing keys" check_no_tracked_secrets
run "Production certification static gate" check_production_certification_static
run "Android store signing fail-closed gate" check_android_store_signing_gate
run "iOS privacy manifest is bundled" check_ios_privacy_manifest
run "Native app and Firebase identifiers agree" check_native_app_identity
run "Release policy and QA artifacts exist" check_release_policy_artifacts
run "Cross-app category and pricing contract" node scripts/validate_cross_app_contracts.mjs

if [[ "$mode" == "full" ]]; then
  run "Admin panel unit tests" bash -lc 'cd apps/admin-panel && npm test'
  run "Admin panel production dependency audit" bash -lc 'cd apps/admin-panel && npm audit --omit=dev --audit-level=high'
  run "Admin panel lint" bash -lc 'cd apps/admin-panel && npm run lint'
  run "Admin panel production build" bash -lc 'cd apps/admin-panel && npm run build'
  run "Cloud Functions production dependency audit" bash -lc 'cd backend/firebase/functions && npm audit --omit=dev --audit-level=high'
  run "Cloud Functions TypeScript build" bash -lc 'cd backend/firebase/functions && npm run build'
  run "Cloudflare Worker production dependency audit" bash -lc 'cd apps/homeowner-app/cloudflare-whatchimp-bot && npm audit --omit=dev --audit-level=high'
  run "Cloudflare Worker TypeScript build" bash -lc 'cd apps/homeowner-app/cloudflare-whatchimp-bot && npm run typecheck'
  run "Firestore and Storage rules emulator tests" bash -lc 'cd backend/firebase/rules-tests && npm test'
  run "Homeowner Flutter analysis" bash -lc 'cd apps/homeowner-app && flutter analyze --no-pub'
  run "Homeowner Flutter tests" bash -lc 'cd apps/homeowner-app && flutter test --no-pub'
  run "Fabricator Flutter analysis" bash -lc 'cd apps/fabricator-app && flutter analyze --no-pub'
  run "Fabricator Flutter tests" bash -lc 'cd apps/fabricator-app && flutter test --no-pub'
  run "Office Suite Flutter analysis" bash -lc 'cd apps/office_suite && flutter analyze --no-pub'
  run "Office Suite Flutter tests" bash -lc 'cd apps/office_suite && flutter test --no-pub'
fi

if (( failures > 0 )); then
  printf '\nProduction readiness failed with %d failing gate(s).\n' "$failures" >&2
  exit 1
fi

printf '\nAll requested production-readiness gates passed.\n'
