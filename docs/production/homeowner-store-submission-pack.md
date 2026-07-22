# Homeowner Store Submission Pack

Release candidate: `1.5.1+31`
Android package: `app.getestimates.hw`
iOS bundle ID: `app.getestimates.hw`
Support contact: `support@getestimates.pk`

This file is the release-owner handoff. Replace every `[REQUIRED]` value and attach the named evidence before submission.

## Store Listing

- App name: Get Estimates
- Android short description: `[REQUIRED - max 80 characters]`
- Full description: `[REQUIRED]`
- Apple subtitle: `[REQUIRED]`
- Primary category: `[REQUIRED]`
- Secondary category: `[OPTIONAL]`
- Keywords: `[REQUIRED FOR APP STORE]`
- Support URL: `[REQUIRED - public HTTPS]`
- Privacy policy URL: `[REQUIRED - public HTTPS]`
- Marketing URL: `[OPTIONAL]`
- Copyright: `[REQUIRED]`

## Visual Assets

- 512 x 512 Play icon: `[ATTACH]`
- 1024 x 1024 App Store icon: `[ATTACH]`
- Play feature graphic: `[ATTACH]`
- Android phone screenshots: `[ATTACH FROM SIGNED RC]`
- Android tablet screenshots: `[ATTACH OR DECLARE UNSUPPORTED]`
- iPhone screenshots for required display sizes: `[ATTACH FROM TESTFLIGHT RC]`
- iPad screenshots: `[ATTACH OR DECLARE UNSUPPORTED]`

Screenshots must use synthetic users and contain no phone numbers, payment proof, private messages, or production identifiers.

## Reviewer Access

- Reviewer phone/account: `[REQUIRED]`
- OTP/reviewer instructions: `[REQUIRED]`
- Features requiring sign-in: profile editing, saved cloud data, messaging, checkout/payment proof, account deletion.
- App Check/reviewer device allowance: `[CONFIRM]`
- Backend environment and seed lifetime: `[CONFIRM]`

Do not place provider secrets, service-account keys, or reusable administrator credentials in reviewer notes.

## Data Declarations

Review the runtime and declare collection/use/linkage accurately for:

- phone number and authentication identifiers;
- profile name, avatar, city, and role;
- project, estimate, board, design, and saved-item content;
- photos uploaded for profile or payment proof;
- messages, support interactions, and notification tokens;
- asset orders, transaction status, term and tax totals;
- diagnostics, Crashlytics, analytics, device/app metadata;
- Firebase App Check attestation signals.

The app does not request device location and explicitly removes advertising identifiers. Verify the final merged Android manifest and App Store privacy questionnaire before upload.

## Permission Purposes

- Camera: add a profile photo or attach payment proof.
- Photo library/media: add profile photos, project images, or payment proof.
- Notifications: estimate, project, message, and transaction updates.

Confirm the permission is requested only when the related feature is used. Denial must leave the app usable and show an actionable explanation.

## Account And Legal

- In-app account deletion path tested: `[ATTACH EVIDENCE]`
- Public deletion instructions URL: `[REQUIRED]`
- Recovery window and deletion policy match backend: `[CONFIRM]`
- Terms URL: `[REQUIRED]`
- Privacy URL: `[REQUIRED]`
- Contact/support SLA: `[REQUIRED]`
- Content rating / age questionnaire: `[COMPLETE]`
- Export compliance: app declares `ITSAppUsesNonExemptEncryption=false`; release owner must confirm this remains accurate.

## Android Delivery

- Private upload keystore available: `[CONFIRM]`
- Highest existing Play/App Store build is below 31: `[CONFIRM]`
- `android/key.properties` configured outside Git: `[CONFIRM]`
- Play App Signing enabled: `[CONFIRM]`
- Upload and Play SHA-1/SHA-256 registered in Firebase Auth/App Check: `[CONFIRM]`
- Signed AAB SHA-256: `[REQUIRED]`
- Play pre-launch report: `[ATTACH]`
- Deobfuscation mapping uploaded: `[CONFIRM]`
- Internal-track result: `[ATTACH]`

## Apple Delivery

- Apple Distribution certificate/profile: `[CONFIRM]`
- APNs key and production entitlement: `[CONFIRM]`
- Sign in with Apple configuration: `[CONFIRM OR REMOVE PROVIDER]`
- App Attest and DeviceCheck configuration: `[CONFIRM]`
- Signed archive validation: `[ATTACH]`
- dSYM upload / Crashlytics symbols: `[CONFIRM]`
- TestFlight processing and internal QA: `[ATTACH]`

## Staging And Production Evidence

- Full automated readiness log: `[ATTACH]`
- Staging destructive-flow matrix: `[ATTACH]`
- Production read-only schema/index/callable parity: `[ATTACH]`
- Credential rotation record: `[ATTACH]`
- Backup/rollback owner: `[NAME]`
- Crash/auth/callable/notification monitoring owner: `[NAME]`
- Internal QA sign-off: `[NAMES AND DATE]`

## Rollout Approval

- Initial percentage: `[REQUIRED]`
- Observation window: `[REQUIRED]`
- Stop conditions: auth failure, pricing error, data loss/cross-user access, payment/order mismatch, crash spike, or notification storm.
- Final release approver: `[REQUIRED]`
