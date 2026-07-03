# Website Firebase Migration Rules

## App Role

`apps/website` is the public-facing web consumer of shared catalog, support-entry, and marketing-facing Firebase flows.

## Shared Backend Knowledge

- Shared backend contract authority lives at the repo root and in `backend/firebase/`.
- Current documented shared backend baseline:
  - `schema_version`: `2026.07.03.3`
  - `firestore_rules_version`: `2026.07.03.3`
  - `firestore_indexes_version`: `2026.07.03.1`
  - `storage_policy_version`: `2026.07.03.1`
- This app must treat the following root files as the only shared backend deployment authority:
  - `E:\Get-Estimates\firebase.json`
  - `E:\Get-Estimates\.firebaserc`
  - `E:\Get-Estimates\firestore.rules`
  - `E:\Get-Estimates\firestore.indexes.json`
  - `E:\Get-Estimates\storage.rules`
  - `E:\Get-Estimates\storage.cors.json`

## Main Shared Collections Read

- `inspiration_gallery`
- `products`
- `categories`
- selected auth/session state through Firebase Auth

## Main Shared Collections Write

- `support_threads/messages` when website support chat is enabled
- `contact_submissions`
- `newsletter_subscribers`
- QR/social tracking collections where website flow owns the event creation

## Mirror Files

- none currently

## Website-Local Firebase Files

- `apps/website/firebase.json`
- `apps/website/.firebaserc`

These files are website deployment/bootstrap helpers only. They do not own shared Firestore schema, shared rules, shared indexes, or shared Storage policy.

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- web Firebase bootstrap and `.env` wiring
- website UI, analytics, and hosting-facing frontend code
- app-local `firebase.json` if it only changes website hosting behavior and not shared backend policy
- app-local `.firebaserc` if it only changes website project alias or hosting-target wiring and not shared backend authority

## Files This App Must Never Treat As Local Authority

- shared Firestore rules
- shared Firestore indexes
- shared Storage rules
- cross-app collection semantics

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Check whether another app already carries a mirrored rules, indexes, or storage artifact for the same contract and keep those mirrors aligned.
4. Update the matching backend docs in `backend/firebase/`.
5. Keep `apps/website/firebase.json` and `apps/website/.firebaserc` scoped to website hosting/bootstrap concerns only.
6. Update `changelogs/website/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not create website-only shortcuts in shared support or catalog collections without documenting cross-app ownership
- do not add public-write behavior without explicit security-model review
- do not treat website hosting config as authority over shared Firebase schema or policy
- do not assume "website has no mirror files" means website can ignore root rule changes; this app still consumes the same shared backend contract as the Flutter apps
