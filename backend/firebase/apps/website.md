# Website Firebase Migration Rules

## App Role

`apps/website` is the public-facing web consumer of shared catalog, support-entry, and marketing-facing Firebase flows.

## Shared Backend Knowledge

- Shared backend contract authority lives at the repo root and in `backend/firebase/`.
- Shared Functions deploy authority also lives only at `E:\Get-Estimates\backend\firebase\functions`.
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
- published `blog_posts`
- selected auth/session state through Firebase Auth

For `inspiration_gallery`, render public tag chips from `categoryTags` only.
Use `searchKeywords` for discovery, never for customer-facing tag chips.

## Main Shared Collections Write

- `support_threads/messages` when website support chat is enabled
- `contact_submissions`
- `newsletter_subscribers`
- QR/social tracking collections where website flow owns the event creation

## Mirror Files

- none currently

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- web Firebase bootstrap and `.env` wiring
- website UI, analytics, and hosting-facing frontend code

## Files This App Must Never Treat As Local Authority

- root `firebase.json`
- root `.firebaserc`
- shared Firestore rules
- shared Firestore indexes
- shared Storage rules
- root `storage.cors.json`
- `backend/firebase/functions`
- cross-app collection semantics

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Update the matching backend docs in `backend/firebase/`.
4. Do not recreate `apps/website/firebase.json`, `apps/website/.firebaserc`, or an app-local shared Functions folder.
5. Update `changelogs/website/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not create website-only shortcuts in shared support or catalog collections without documenting cross-app ownership
- do not add public-write behavior without explicit security-model review
- do not treat website hosting config as authority over shared Firebase schema or policy
- do not assume "website has no mirror files" means website can ignore root rule changes; this app still consumes the same shared backend contract as the Flutter apps
- do not recreate app-level `firebase.json`, `.firebaserc`, shared rules, shared indexes, shared storage policy, or app-local `functions/` folders
