# Homeowner App Release Audit

## Scope

This document tracks the current release-readiness state of the Flutter homeowner app at:

- Project: `apps/homeowner-app`
- Bundle ID / package ID:
  - iOS: `app.getestimates.hw`
  - Android: `app.getestimates.hw`

## Current Release Snapshot

- `flutter analyze` passes.
- `flutter test` passes.
- Permission prompt timing has been fixed.
- Security/config/log scrub has been completed.
- Android app bundle packaging passes.
- iOS Recaptcha packaging issue has been fixed.
- Sign in with Apple entitlement exists in iOS entitlements.
- Android release signing is still pending on the release PC.
- Final iOS export is still blocked by Apple account/provisioning setup.
- Manual real-device QA is still pending sign-off.
- Store listing assets and legal/store metadata are still pending.

## 14-Point Audit

### 1. App functionality readiness

- [x] Login / signup flows are implemented.
- [x] Core app screens and release codepaths are present.
- [x] Permission timing behavior was fixed so prompts are requested at point of use.
- [ ] Production functionality readiness is fully signed off.

Reason if not done:
- Real-device final QA is still pending, so working code exists but end-to-end release sign-off on both platforms is not complete yet.

### 2. Testing before release

- [ ] Real-device release testing is complete.

Reason if not done:
- The manual QA matrix is still pending for Android low/mid/newer devices, older/newer iPhones, slow network, restart, uploads, deep flows, and notification behavior.

### 3. Security checklist

- [x] Hardcoded secret scrub and monitoring config cleanup were completed.
- [x] Sensitive logging was reduced.
- [x] HTTPS/backend production configuration work was addressed in release prep.
- [ ] Final production security checklist is fully closed.

Reason if not done:
- Final legal/store release validation and a last release-environment verification pass are still needed before public launch.

### 4. Store accounts

- [ ] Store account readiness is fully complete.

Reason if not done:
- Google Play Console use is expected, but Android signing is still pending on the release PC.
- Apple Developer/App Store Connect submission is blocked by Apple account/provisioning setup on the release machine.

### 5. Build configuration

- [x] Android release packaging succeeds.
- [x] iOS native packaging issue around Recaptcha was fixed.
- [x] Bundle/package ID remains `app.getestimates.hw`.
- [x] Sign in with Apple entitlement is present.
- [ ] Final platform build configuration is fully complete.

Reason if not done:
- Android signed release generation is still pending with the upload keystore.
- iOS final archive/export is blocked until the Apple account, provisioning profile, and Sign in with Apple capability are fully configured in the release environment.

### 6. App store listing assets

- [ ] Store listing assets are complete.

Reason if not done:
- App name confirmation, descriptions, screenshots, feature graphic, keywords, support URL, privacy policy URL, and release notes are still pending.

### 7. Privacy and legal requirements

- [ ] Privacy/legal requirements are complete.

Reason if not done:
- Public Privacy Policy URL is still pending.
- Data deletion policy/process is still pending.
- Google Play Data Safety and App Store Privacy labels are still pending.
- Support URL and final legal metadata are still pending.

### 8. Permissions justification

- [x] Notification permission timing is delayed to relevant flows.
- [x] Camera/location requests were moved to point of use for AR/features.
- [x] First-login permission overreach was removed.
- [ ] Final permission justification review is fully signed off.

Reason if not done:
- Manual verification on real Android and iPhone devices is still required to confirm release behavior matches policy expectations in all permission scenarios.

### 9. Payments and subscriptions

- [ ] Payment release readiness is fully signed off.

Reason if not done:
- Payment proof upload flows exist and are monitored, but final real-device QA and release-business validation are still pending.
- Store-policy classification and any final provider/review validation still need explicit submission-time confirmation.

### 10. Analytics and crash reporting

- [x] Crash/monitoring coverage was significantly improved.
- [x] Global Flutter errors, async/platform errors, Firebase/notification failures, and major custom error paths were instrumented.
- [x] Backend-side monitoring redaction exists.
- [ ] Monitoring rollout is fully complete.

Reason if not done:
- Backend/dashboard monitoring needed deployment and live verification during release prep.
- A final production dashboard verification and cleanup of temporary recovery workarounds is still advisable before broad release.

### 11. Backend readiness

- [x] Monitoring backend hardening and dashboard security work were implemented.
- [x] Backend build/tests were passing in prior QA status.
- [x] Error monitoring, auth hardening, and sanitization work were addressed.
- [ ] Full backend release readiness is fully signed off.

Reason if not done:
- Final production backend validation should still be confirmed for the full homeowner release surface, not only the monitoring subsystem.

### 12. CI/CD and release process

- [x] Release documentation templates were created.
- [x] Rollback plan and signing checklists were drafted.
- [ ] Full release-process readiness is complete.

Reason if not done:
- Final staged rollout execution, release notes completion, store upload steps, and owner sign-off are still pending.

### 13. Final pre-deployment checklist

- [ ] Final pre-deployment checklist is complete.

Reason if not done:
- Signed Android release artifact is still pending.
- Final iOS export is still blocked.
- Real-device QA is still pending.
- Store/legal assets are still pending.

### 14. Most common rejection reasons avoided

- [x] Permission timing issues identified in audit were fixed.
- [x] Prior packaging/analyzer/security blockers were addressed.
- [ ] Rejection-risk closure is fully complete.

Reason if not done:
- Missing public legal URLs, incomplete store assets, pending manual QA, pending Android signing, and blocked iOS provisioning still leave avoidable review risk if submitted now.

## Platform Readiness Summary

### Android

- Build packaging: ready
- Release signing: pending
- Play upload readiness: pending signed artifact, store assets, legal metadata, and QA sign-off

### iOS

- Native packaging: ready
- Archive/export signing: blocked
- App Store upload readiness: blocked until Apple account/provisioning is fixed and store/legal metadata is complete

## Current Release Blockers

1. Android release signing must be completed on the release PC using the existing upload keystore.
2. iOS release export requires:
   - active Apple Developer account in Xcode on the release Mac
   - provisioning profile for `app.getestimates.hw`
   - Sign in with Apple capability enabled for the App ID
   - refreshed profile including `com.apple.developer.applesignin`
3. Manual QA matrix must be completed on real Android and iPhone devices.
4. Public-facing legal/store assets are still required:
   - Privacy Policy URL
   - support URL
   - data deletion policy/process
   - screenshots and listing copy

## Exit Criteria Before Submission

- Signed Android release artifact created on the release PC.
- iOS archive/export succeeds on release Mac with valid provisioning.
- Manual QA matrix completed with pass/fail notes.
- Store listing assets uploaded and reviewed.
- Privacy/legal requirements completed for both stores.
- Release notes finalized.
