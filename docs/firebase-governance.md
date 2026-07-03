# GetEstimates Firebase Governance

Use this document as the shared Firebase ownership map for the whole repo.

For the full schema, security, versioning, and migration contract, use:

- [backend/firebase/README.md](/E:/Get-Estimates/backend/firebase/README.md)

## Rule

GetEstimates uses one interconnected Firebase backend.

- Shared schema, shared Firestore rules, shared Firestore indexes, and shared Storage rules are designed at the repo root first.
- Every backend contract change must be handled in the same slice across:
  - root shared source of truth
  - relevant changelog entries

## Root Authoritative Files

- [firebase.json](/E:/Get-Estimates/firebase.json)
- [.firebaserc](/E:/Get-Estimates/.firebaserc)
- [firestore.rules](/E:/Get-Estimates/firestore.rules)
- [firestore.indexes.json](/E:/Get-Estimates/firestore.indexes.json)
- [storage.rules](/E:/Get-Estimates/storage.rules)
- [storage.cors.json](/E:/Get-Estimates/storage.cors.json)

## App Mirror Matrix

| App | Firestore Rules Mirror | Firestore Indexes Mirror | Storage Rules Mirror | App Firebase Config | Platform Bootstrap |
| --- | --- | --- | --- | --- | --- |
| homeowner-app | none | none | none | `apps/homeowner-app/firebase.json` | `apps/homeowner-app/lib/firebase_options.dart`, Android/iOS Firebase files |
| fabricator-app | none | none | none | `apps/fabricator-app/firebase.json` | `apps/fabricator-app/lib/firebase_options.dart`, Android/iOS Firebase files |
| office_suite | none | none | none currently | `apps/office_suite/firebase.json` | `apps/office_suite/lib/firebase_options.dart` |
| admin-panel | none currently | none currently | none currently | none currently | app-local web env/bootstrap only |
| website | none currently | none currently | none currently | `apps/website/firebase.json`, `apps/website/.firebaserc` | app-local web env/bootstrap only |

## Root-Only Shared Backend Rule

Shared backend deployment artifacts now live only at the repo root.

- Do not recreate app-level `firestore.rules` mirrors.
- Do not recreate app-level `firestore.indexes.json` mirrors.
- Do not recreate app-level `storage.rules` mirrors.
- If a future tool truly requires an app-local copy, document the reason first and re-add it only as an explicitly governed exception.

## What Can Stay App-Specific

These may differ by app and are not required to match root:

- `firebase_options.dart`
- `google-services.json`
- `GoogleService-Info.plist`
- app-local `firebase.json` when it is used for app-specific hosting or deployment shape
- app-local `.firebaserc` when it is used for app-specific project alias or hosting target wiring
- package id, bundle id, entitlements, manifest wiring, SHA config, and bootstrap code

## Safe Update Workflow

1. Identify whether the change affects schema, rules, indexes, or shared storage policy.
2. Edit the root authoritative file first.
3. Verify you did not introduce unrelated rule changes for other apps.
4. Update app and repo changelogs as required.

## Notes

- App-specific Firebase config is allowed.
- Website-local `firebase.json` and `.firebaserc` are deployment helpers, not shared backend authority.
- Homeowner, fabricator, and Office Suite no longer carry shared rules, indexes, or storage mirrors.
- Shared backend contract drift is not allowed.
- This file is the mirror and ownership matrix only; the full contract lives under `backend/firebase/`.
