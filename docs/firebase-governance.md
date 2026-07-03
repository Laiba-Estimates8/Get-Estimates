# GetEstimates Firebase Governance

Use this document as the shared Firebase ownership map for the whole repo.

For the full schema, security, versioning, and migration contract, use:

- [backend/firebase/README.md](/E:/Get-Estimates/backend/firebase/README.md)

## Rule

GetEstimates uses one interconnected Firebase backend.

- Shared schema, shared Firestore rules, shared Firestore indexes, and shared Storage rules are designed at the repo root first.
- App-level copies are allowed only as mirrors for app-local tooling or deployment convenience.
- If a mirrored app file exists, it must match the root shared file for that artifact type.
- Never update one mirrored app file alone.
- Every backend contract change must be handled in the same slice across:
  - root shared source of truth
  - every mirrored app file of the same artifact type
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
| homeowner-app | `apps/homeowner-app/firestore.rules` | `apps/homeowner-app/firestore.indexes.json` | `apps/homeowner-app/storage.rules` | `apps/homeowner-app/firebase.json` | `apps/homeowner-app/lib/firebase_options.dart`, Android/iOS Firebase files |
| fabricator-app | `apps/fabricator-app/firestore.rules` | `apps/fabricator-app/firestore.indexes.json` | `apps/fabricator-app/storage.rules` | `apps/fabricator-app/firebase.json` | `apps/fabricator-app/lib/firebase_options.dart`, Android/iOS Firebase files |
| office_suite | `apps/office_suite/firestore.rules` | `apps/office_suite/firestore.indexes.json` | none currently | `apps/office_suite/firebase.json` | `apps/office_suite/lib/firebase_options.dart` |
| admin-panel | none currently | none currently | none currently | none currently | app-local web env/bootstrap only |
| website | none currently | none currently | none currently | `apps/website/firebase.json`, `apps/website/.firebaserc` | app-local web env/bootstrap only |

## What Must Match Root Exactly

The following mirrored app files must stay byte-for-byte aligned with the root shared contract of the same type:

- app-level `firestore.rules` mirrors
- app-level `firestore.indexes.json` mirrors
- app-level `storage.rules` mirrors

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
3. Sync every mirrored app file of that same artifact type.
4. Verify you did not introduce unrelated rule changes for other apps.
5. Update app and repo changelogs as required.

## Notes

- App-specific Firebase config is allowed.
- Website-local `firebase.json` and `.firebaserc` are deployment helpers, not shared backend authority.
- Shared backend contract drift is not allowed.
- If a new app needs mirrored backend files, add it to this matrix when the files are created.
- This file is the mirror and ownership matrix only; the full contract lives under `backend/firebase/`.
