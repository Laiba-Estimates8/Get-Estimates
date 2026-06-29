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

- Status: ⚠️ Partially Done
- What is done:
  - Login / signup flows are implemented.
  - Core app screens and release codepaths are present.
  - Permission timing behavior was fixed so prompts are requested at point of use.
- What remains:
  - Final end-to-end release confirmation on real Android and iPhone devices.
- Reason, if not fully done:
  - Manual real-device QA is still pending, so app behavior has not been fully validated in final release conditions.

### 2. Testing before release

- Status: 🧪 Needs QA
- What is done:
  - Release QA areas have been documented in the manual device matrix.
- What remains:
  - Real-device testing across Android and iPhone coverage.
  - Slow network, restart, upload, notification, and deep-flow validation.
- Reason, if not fully done:
  - The manual QA matrix is still pending for required real-device and network-condition scenarios.

### 3. Security checklist

- Status: ⚠️ Partially Done
- What is done:
  - Hardcoded secret scrub and monitoring config cleanup were completed.
  - Sensitive logging was reduced.
  - HTTPS/backend production configuration work was addressed in release prep.
- What remains:
  - Final release-environment verification.
  - Confirmation that no temporary release recovery workarounds remain before broad launch.
- Reason, if not fully done:
  - Security-related prep is substantially improved, but final production verification is still required.

### 4. Store accounts

- Status: ⚠️ Partially Done
- What is done:
  - Release planning assumes Google Play Console and Apple submission workflows.
- What remains:
  - Android release signing on the release PC.
  - Apple account/provisioning setup on the release machine.
- Reason, if not fully done:
  - Store submission access is not blocked conceptually, but the actual release environments are not yet fully ready for both stores.

### 5. Build configuration

- Status: ⚠️ Partially Done
- What is done:
  - Android release packaging succeeds.
  - iOS native packaging issue around Recaptcha was fixed.
  - Bundle/package ID remains `app.getestimates.hw`.
  - Sign in with Apple entitlement is present.
- What remains:
  - Android signed release generation with the upload keystore.
  - iOS final archive/export with valid Apple account and provisioning.
- Reason, if not fully done:
  - Packaging readiness is good, but final signed release output is still pending on both platform-specific release environments.

### 6. App store listing assets

- Status: ❌ Not Done / Blocked
- What is done:
  - Store listing requirements are documented.
- What remains:
  - Final app name confirmation.
  - Descriptions, screenshots, feature graphic, keywords, support URL, Privacy Policy URL, and release notes.
- Reason, if not fully done:
  - Required listing content and visual assets are still pending.

### 7. Privacy and legal requirements

- Status: ❌ Not Done / Blocked
- What is done:
  - Privacy/legal requirement categories have been identified and documented.
- What remains:
  - Public Privacy Policy URL.
  - Data Deletion Policy URL/process.
  - Support URL.
  - Google Play Data Safety.
  - App Store Privacy labels.
- Reason, if not fully done:
  - Required public legal URLs and store privacy disclosures are still missing.

### 8. Permissions justification

- Status: 🧪 Needs QA
- What is done:
  - Notification permission timing is delayed to relevant flows.
  - Camera/location requests were moved to point of use for AR/features.
  - First-login permission overreach was removed.
- What remains:
  - Real-device verification of permission prompts, deny/allow paths, and duplicate-prompt behavior.
- Reason, if not fully done:
  - Permission logic was fixed in code, but release behavior still needs QA confirmation on real devices.

### 9. Payments and subscriptions

- Status: ⚠️ Partially Done
- What is done:
  - Payment proof upload flows exist.
  - Monitoring coverage for payment-related failures has been added.
- What remains:
  - Real-device QA of payment-related flows.
  - Final business/store-policy validation for release submission.
- Reason, if not fully done:
  - Payment-related codepaths exist, but final release validation is still pending.

### 10. Analytics and crash reporting

- Status: ⚠️ Partially Done
- What is done:
  - Crash/monitoring coverage was significantly improved.
  - Global Flutter errors, async/platform errors, Firebase/notification failures, and major custom error paths were instrumented.
  - Backend-side monitoring redaction exists.
- What remains:
  - Final production verification of monitoring behavior.
  - Cleanup of temporary recovery workarounds, if still present at release time.
- Reason, if not fully done:
  - Monitoring is much stronger, but production verification and final cleanup are still needed.

### 11. Backend readiness

- Status: ⚠️ Partially Done
- What is done:
  - Monitoring backend hardening and dashboard security work were implemented.
  - Backend build/tests were passing in prior QA status.
  - Error monitoring, auth hardening, and sanitization work were addressed.
- What remains:
  - Final production backend validation for the complete homeowner release surface.
- Reason, if not fully done:
  - Monitoring/backend release work is advanced, but final end-to-end production validation is still required.

### 12. CI/CD and release process

- Status: ⚠️ Partially Done
- What is done:
  - Release documentation templates were created.
  - Rollback plan and signing checklists were drafted.
- What remains:
  - Final staged rollout execution.
  - Release notes completion.
  - Store upload execution and owner sign-off.
- Reason, if not fully done:
  - Process documentation exists, but the operational release steps have not been completed.

### 13. Final pre-deployment checklist

- Status: ❌ Not Done / Blocked
- What is done:
  - Pre-deployment requirements are documented.
- What remains:
  - Signed Android release artifact.
  - Final iOS export.
  - Manual real-device QA.
  - Store and legal asset completion.
- Reason, if not fully done:
  - Multiple submission blockers remain open, so the final checklist cannot be closed.

### 14. Most common rejection reasons avoided

- Status: ⚠️ Partially Done
- What is done:
  - Permission timing issues identified in audit were fixed.
  - Prior packaging, analyzer, and security blockers were addressed.
- What remains:
  - Public legal URLs.
  - Store assets and listing copy.
  - Manual QA completion.
  - Android signing.
  - iOS provisioning/export readiness.
- Reason, if not fully done:
  - The app is in a stronger state, but several common review/rejection risks still remain if submitted now.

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
