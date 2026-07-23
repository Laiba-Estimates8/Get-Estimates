# Homeowner Final Production Audit Report

Audit date: 2026-07-22
Release candidate: `1.5.1+31`
Application ID / bundle ID: `app.getestimates.hw`

## Executive Result

The repository-level production gate passes for the Homeowner app, Fabricator app, Office Suite, Admin panel, Cloud Functions, Firestore rules, and Storage rules. The optimized Android release APK installs and launches on an Android 17 ARM64 emulator configured for 16 KB pages.

The release is code-complete for internal testing, but it is not yet eligible for public store submission. The remaining blockers require private credentials, store accounts, signed artifacts, staging/production access, or physical-device evidence and cannot be truthfully certified from source code.

## Automated Evidence

Run from the repository root:

```bash
bash scripts/production_readiness.sh full
```

Verified gates:

- tracked credential/signing-file rejection;
- Android store bundle signing fails closed without the private upload key;
- native app identifiers match Firebase app identifiers;
- iOS privacy manifest is bundled;
- canonical 12-category and estimate-pricing contract across homeowner/admin;
- Admin: 38 unit tests, lint, production dependency audit, and production build;
- Functions: TypeScript build and high/critical production dependency audit;
- Firestore and Storage rules emulator role suite;
- Homeowner: analysis and 79 tests;
- Fabricator: analysis and 84 tests;
- Office Suite: analysis and 13 tests.

CI reproduces these gates on pull requests and pushes to `main` using Node 20, Java 21, and stable Flutter.

## Security And Data Integrity

- Removed a tracked environment file containing service credentials. The exposed credentials still require provider-side rotation.
- Added App Check enforcement to the asset-purchase callable and server-side validation of authentication, role, product, term order, totals, proof ownership, MIME type, and 10 MB file limit.
- Removed the local fake-card path that persisted PAN/CVC-like data.
- Checkout submission is idempotent and the server recomputes the 50% term amount and 13% tax.
- Account deletion supports recovery, then removes owned Firestore data, Storage objects, phone index, and Auth identity.
- Firestore and Storage access are covered by guest, homeowner, fabricator, MA&G, finance, and admin role tests.
- Android backup is disabled, ad identifiers are removed, and release App Check uses Play Integrity.
- iOS release entitlements declare production push and App Attest; DeviceCheck is the runtime fallback.

## Product And Cross-App Contract

- Home exposes exactly 12 categories in the approved order.
- Estimates are enabled only for Main Gates, Entrance Doors, Room Doors, Windows, Railings, Safety Grills, Wardrobe Panels, and Ceilings.
- Kitchen Cabinets, Clothing Wardrobe, and Space Designer remain browse/save-only.
- Architecture behavior is route-specific: asset purchase from Home, board-only estimate from Build Boards, and design-only saving from Renovation & Designs.
- Board estimates do not enter My Estimates, profile counts, home shortcuts, Firestore saved-estimate sync, or duplicate notifications.
- Renovation designs remain board-local and do not enter My Designs.
- Admin category classification prevents cross-category leakage and enforces structured Window metadata before publish.
- Admin purchase-order review and homeowner transaction status use the same server-owned order records.

## Performance And Package Audit

- Admin routes are lazy-loaded; the base bundle is approximately 260 KB minified / 82 KB gzip. The large category module remains route-split.
- Homeowner image assets were bounded to their display needs and zero-reference duplicates were removed.
- Homeowner bundled assets fell from approximately 99 MB to 30 MB.
- Split release APKs fell from approximately 135-139 MB to 63-66 MB:
  - ARMv7: 62.7 MB
  - ARM64: 64.2 MB
  - x86_64: 66.0 MB
- The ARM64 release APK installed and launched successfully on the Android 17 / 16 KB-page emulator.
- The installed candidate reports `versionCode 2031`, `minSdk 24`, and `targetSdk 36`.
- The ARM64 release APK SHA-256 is `024917bc465cc811155c523306e3ad49e69c563084daec62823548b15b3d85db`.
- The merged release manifest contains no location or advertising-ID permission. Its user-facing permissions are limited to camera, notifications, and image-library access required by profile and payment-proof flows.
- Unused full camera-plugin binaries and unused Android/iOS location declarations were removed. Camera remains available through the image picker for profile photos and payment proof.

## Dependency Risk

- Admin production dependency audit reports zero vulnerabilities after lockfile remediation.
- Functions has no high or critical production advisories. A transitive moderate `uuid` advisory remains through the current Firebase Admin/Google Cloud dependency tree. The suggested automated remediation is breaking and unsuitable for an unreviewed release jump; schedule a Firebase Admin major-version compatibility branch and emulator regression pass.
- Flutter has newer packages available, including major releases. They were not bulk-upgraded in this release because doing so would increase regression risk after the full suite passed. Apply upgrades incrementally after release with the same gate.

## Native Build Evidence

- Android split release APK: passed.
- Android Play AAB: intentionally blocked until `android/key.properties` and the private upload keystore exist.
- iOS unsigned build: CocoaPods dependency download was blocked by DNS failure resolving GitHub, not by a Dart/Flutter compile error. Re-run on the signed release machine with reliable network access.
- No Apple Distribution identity/provisioning evidence or Play upload key is present in the workspace, as expected for private release material.

## Public Release Blockers

1. Rotate every credential that existed in the removed environment file and attach rotation confirmation.
2. Create/verify the Android upload keystore, register Play App Signing SHA fingerprints in Firebase, and produce a signed AAB.
3. Produce an iOS distribution archive with valid provisioning, APNs, App Attest, and TestFlight processing.
4. Run the destructive QA matrix against a staging Firebase mirror; verify production read-only parity.
5. Complete real-device OTP, notification, camera/photo, offline/reconnect, deep-link, PDF share/download, accessibility, theme, and screen-size testing.
6. Complete Play Data Safety, Apple App Privacy, account deletion, reviewer-access, content rating, screenshots, and support/privacy URL forms.
7. Confirm Crashlytics symbol/mapping upload, rollback owner, backups, monitoring alerts, and internal-test sign-off.

## Release Decision

Current decision: **approved for signed internal QA after the blockers above are supplied; not approved for public rollout yet.**

Use `homeowner-production-qa-matrix.md` for execution evidence and `homeowner-store-submission-pack.md` for store handoff.
