# App Review Demo Accounts

Dedicated reviewer identities use the shared `get-estimates-pk` Firebase project and the existing professional access contracts. They are test identities, not real approved businesses.

## Fabricator reviewer setup

The reviewer account created on 2026-10-15 has only the `fabricator` role and no administrator custom claims. Its password and exact login identity are stored in a private local credential file outside the repository. The password is also stored as an encrypted `REVIEW_PASSWORD` secret in the authorized Codemagic simulator test workflow. Do not commit credentials or include them in logs.

The existing phone/password login maps the entered Pakistani local number to the app's synthetic email identity. The dummy account does not bind a real phone number in Firebase Authentication and does not claim real phone ownership. No OTP, WhatsApp message, KYC document, bid, customer message, or paid subscription was created during provisioning.

## Verification and visibility

- `users/{uid}` carries the normal Fabricator role, active account state, and clearly labeled reviewer-only identity.
- `fabricators_verification/{uid}` uses the existing `verified` status accepted by the app's professional access resolver. This is a reviewer-only access record; no real KYC evidence is asserted.
- Both identity records carry `isDemoAccount: true` and `reviewOnly: true` audit metadata.
- `fabricators/{uid}.publicProfileEnabled` must remain `false`.

Current public projection enables directory visibility only for an exact `approved` verification decision, whereas the app accepts `verified` for access. Keep these concerns separate for this test identity. Do not change the reviewer verification status to `approved` without addressing public visibility first. The current projection ignores the reviewer audit flags when deciding visibility, so the false public visibility value was independently read back after projection ran.

This setup changes only dedicated account records; it does not change deployed Firestore rules, indexes, functions, or other users. It is not a new authorization bypass in application code.

## Required evidence before submission

Successful account provisioning does not establish successful app login. Confirm password sign-in on an iOS simulator without WhatsApp installed, approved access as resolved by the app, relevant screen rendering, logout/relogin, and review data before providing the credentials to Apple.

The Fabricator account does not establish Designer coverage. Designer access, paid flows, messaging, bid submission, and App Store Connect metadata updates require their own verification.

## Evidence locations

Non-secret account and test evidence is saved under `output/fabricator-app-review-2026-10-15/`. The simulator test harness is `tmp/codemagic-fabricator-simulator-2026-10-15.sh` and is injected only into the disposable CI checkout. No Flutter application source is modified by this setup.
