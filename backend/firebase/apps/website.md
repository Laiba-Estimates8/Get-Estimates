# Website Firebase Migration Rules

## App Role

`apps/website` is the public-facing web consumer of shared catalog, support-entry, and marketing-facing Firebase flows.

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

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- web Firebase bootstrap and `.env` wiring
- website UI, analytics, and hosting-facing frontend code
- app-local `firebase.json` if it only changes website hosting behavior and not shared backend policy

## Files This App Must Never Treat As Local Authority

- shared Firestore rules
- shared Firestore indexes
- shared Storage rules
- cross-app collection semantics

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Update the matching backend docs in `backend/firebase/`.
4. No app mirror sync is needed unless mirrors are added later.
5. Update `changelogs/website/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not create website-only shortcuts in shared support or catalog collections without documenting cross-app ownership
- do not add public-write behavior without explicit security-model review
- do not treat website hosting config as authority over shared Firebase schema or policy
