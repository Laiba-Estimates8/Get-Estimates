# Homeowner Production Release Readiness

Last updated: 2026-07-22
Target app: `apps/homeowner-app`
Current version: `1.5.1+31`
Android application ID: `app.getestimates.hw`
iOS bundle ID: `app.getestimates.hw`

## Release Standard

A release is eligible for internal distribution only when:

1. `bash scripts/production_readiness.sh full` passes from a clean dependency install.
2. The staging Firebase destructive-flow suite in `homeowner-production-qa-matrix.md` passes.
3. Production is checked read-only for schema, indexes, callable availability, Storage paths, App Check, and role claims.
4. Android AAB is signed with the private upload key and validated by Play Console pre-launch reports.
5. iOS archive is signed with the distribution profile and validated by App Store Connect/TestFlight.
6. Privacy, Data Safety, App Privacy, account deletion, support, and reviewer-access forms match actual runtime behavior.
7. Internal testing completes before any staged public rollout.

## Automated Gates

The repository gate checks:

- no tracked `.env`, keystore, signing certificate, service-account file, or private key;
- Android Play bundle signing fails closed without `android/key.properties`;
- iOS privacy manifest exists and is bundled;
- homeowner/admin category IDs and labels match `contracts/homeowner-production-contract.json`;
- Windows remains Aluminum-only in active UI and has no `frameWidth` input;
- Pricing V2 has no active uPVC editor;
- admin tests, lint, and production build;
- Cloud Functions TypeScript build;
- Firestore and Storage rules emulator role tests;
- Flutter analysis and tests for homeowner, fabricator, and Office Suite.

Run:

```bash
bash scripts/production_readiness.sh full
```

The same gates run on pushes and pull requests to `main` through `.github/workflows/production-readiness.yml`.

## Production Category Contract

Visible homeowner categories are exactly:

1. Main Gates
2. Entrance Doors
3. Room Doors
4. Windows
5. Railings
6. Safety Grills
7. Kitchen Cabinets
8. Clothing Wardrobe
9. Wardrobe Panels
10. Space Designer
11. Ceilings
12. Architecture

Instant/product estimate flows are enabled for Main Gates, Entrance Doors, Room Doors, Windows, Railings, Safety Grills, Wardrobe Panels, and Ceilings.

Kitchen Cabinets, Clothing Wardrobe, and Space Designer are browse/save-only. Architecture uses plot-size gallery and asset purchase from Home, board-only Architecture estimates from Build Boards, and design-only saving from Renovation & Designs.

Board estimates are local board records. They must not enqueue Firestore saved-estimate sync, increment My Estimates, create home shortcuts, or generate duplicate notifications. Renovation designs must remain inside their board and must not enter My Designs.

## Firebase Contract

- Public OTP roles are canonicalized to `homeOwner` or `fabricator`.
- New homeowner OTP completion creates/merges `users/{uid}` with phone, roles, timestamps, and supplied name/city.
- Successful login during the deletion recovery window cancels pending deletion.
- Legacy UID migration returns a custom token and updates the phone index.
- App Check uses Play Integrity in Android release and App Attest with DeviceCheck fallback on Apple release.
- Firestore and Storage rules test guest, homeowner, fabricator, MA&G, finance office, and admin access.
- Scheduled account deletion removes owned Firestore documents, Storage objects, phone indexes, and Auth accounts after the recovery window.

## Store Submission Pack

Before submission, attach or confirm:

- app name, subtitle/short description, full description, category, and keywords;
- support URL and public privacy-policy URL using `support@getestimates.pk`;
- account-deletion instructions and an in-app deletion path;
- Android phone/tablet and iPhone/iPad screenshots from the release candidate;
- feature graphic, app icon, age/content rating, and reviewer notes;
- a reviewer test phone/account and OTP instructions that do not expose production secrets;
- Play Data Safety and Apple App Privacy answers covering phone, profile, city/location, photos, messages, projects, estimates, purchases/payment proof, diagnostics, analytics, and notifications;
- export-compliance answer (`ITSAppUsesNonExemptEncryption=false` is currently declared);
- push-notification entitlement and APNs key validation;
- camera, photo-library, and notification permission copy checked against real use;
- Play App Signing SHA-1/SHA-256 added to Firebase phone-auth configuration;
- Apple Sign In configuration reviewed if that provider is offered to users.

## Mandatory Manual Blockers

These items cannot be certified by source code alone:

1. Rotate the GROQ and WhatsApp credentials that were previously committed. Removing the file does not revoke exposed values.
2. Create/verify the private Android upload keystore and `android/key.properties`; build and upload an AAB, not only an APK.
3. Validate Apple distribution certificates, provisioning, App Attest, APNs, associated Firebase app, and TestFlight archive.
4. Run real-device OTP tests for new signup, existing login, resend/fallback, conflict, legacy migration, logout/login, and deletion recovery.
5. Run real-device push, background notification, camera/photo picker, PDF download/share, deep-link/back navigation, and offline/reconnect tests.
6. Validate payment-proof/asset-purchase workflows against the production business process and transaction history.
7. Complete accessibility, dark mode, low-memory, slow-network, and representative small/large-screen visual QA.
8. Confirm staging backups and rollback owners before destructive tests or migrations.

## Rollout

1. Freeze schema and category contract.
2. Deploy rules/functions/admin to staging and run the full QA matrix.
3. Verify production read-only parity and indexes.
4. Release to internal Android track and TestFlight.
5. Monitor Crashlytics, callable errors, auth conversion, gallery latency, estimate failures, and notification delivery.
6. Promote to a small staged percentage only after the internal exit criteria pass.
7. Pause rollout on auth, data-loss, pricing, payment, crash, or permission regressions.
