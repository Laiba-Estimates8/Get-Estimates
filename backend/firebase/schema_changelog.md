# Shared Firebase Schema Changelog

This file tracks forward-only shared backend contract changes.

## Versioning Rule

Record a new entry whenever one or more of these change:

- Firestore schema contract
- Firestore rules
- Firestore indexes
- Storage policy
- hosting-backed backend contract that changes app/backend behavior

## 2026-07-03 - Baseline Governance And Contract Documentation

- `schema_version`: `2026.07.03.1`
- `firestore_rules_version`: `2026.07.03.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What was established:

- root deploy files remain the operational Firebase authority
- `backend/firebase/` now defines the readable shared backend contract
- Firestore collections and Storage paths were documented from the current root rules
- current composite indexes were cataloged from the root indexes file
- per-app migration rule documents were added so every app knows how to change shared backend contracts safely

Related migration record:

- [2026-07-03-001-shared-firebase-governance-baseline.md](./migrations/2026-07-03-001-shared-firebase-governance-baseline.md)

## 2026-07-03 - Fabricator Access Compatibility Fix

- `schema_version`: `2026.07.03.2`
- `firestore_rules_version`: `2026.07.03.2`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What changed:

- `bid_projects` list visibility now allows signed-in fabricators to fetch marketplace listings that the app then filters client-side by taxonomy
- `notifications` rules now honor both `targetUserId` and legacy `userId` ownership fields for read, list, create, and update paths

Why:

- the fabricator app was logging in successfully but failing to fetch bids, submitted project state, and notifications because the runtime rule contract no longer matched the app's live query shapes and historical notification documents

Related migration record:

- [2026-07-03-002-fabricator-access-compatibility-fix.md](./migrations/2026-07-03-002-fabricator-access-compatibility-fix.md)

## 2026-07-03 - Fabricator Verification Prompt And Response Read Compatibility

- `schema_version`: `2026.07.03.3`
- `firestore_rules_version`: `2026.07.03.3`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What changed:

- fabricator response reads under `bid_projects/{projectId}/responses/{responseId}` now allow the signed-in fabricator to perform direct existence reads against their own response doc path when the app checks `responses/{uid}` first
- fabricator auth and shell flows now treat `verification required` as a signed-in but limited access state rather than a forced immediate route push, with the app prompting for verification from the shell instead

Why:

- the fabricator app was still logging `PERMISSION_DENIED` on direct bid-response document lookups used to detect whether the signed-in vendor had already submitted a bid
- non-verified fabricators needed to remain signed in and able to browse the shell while being prompted to complete verification only when they choose or when they attempt protected actions

Related migration record:

- [2026-07-03-003-fabricator-verification-prompt-and-response-read-fix.md](./migrations/2026-07-03-003-fabricator-verification-prompt-and-response-read-fix.md)

## 2026-07-03 - Root-Only Shared Firebase Artifact Governance

- `schema_version`: `2026.07.03.3`
- `firestore_rules_version`: `2026.07.03.3`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What changed:

- retired the app-level mirrored shared `firestore.rules`, `firestore.indexes.json`, and `storage.rules` files under app folders
- updated shared Firebase governance so shared rules, indexes, and storage policy are managed only from the repo root
- updated app-facing migration docs and READMEs to treat app-local Firebase files as bootstrap or deployment helpers only

Why:

- mirrored shared backend artifacts were adding avoidable drift risk and duplicated update work
- the repo now uses one explicit root-only operational authority for shared Firebase deployment behavior

Related migration record:

- [2026-07-03-004-root-only-shared-firebase-artifacts.md](./migrations/2026-07-03-004-root-only-shared-firebase-artifacts.md)

## 2026-07-03 - Fabricator Verification Storage Content-Type Compatibility Fix

- `schema_version`: `2026.07.03.4`
- `firestore_rules_version`: `2026.07.03.3`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.2`

What changed:

- relaxed the shared Storage policy for `fabricators/licenses/{uid}/...` uploads so signed-in fabricators can upload verification license images when Firebase Storage reports a valid image content type that is not exactly one of the previously hard-coded two values

Why:

- the fabricator verification flow was signing users in successfully but failing the company-license upload with `StorageException` `403 Permission denied` during verification submission
- the app already restricts the selected file to JPG or PNG, so the shared Storage policy only needed to stop over-constraining the reported image MIME subtype

Related migration record:

- [2026-07-03-005-fabricator-verification-storage-content-type-compatibility-fix.md](./migrations/2026-07-03-005-fabricator-verification-storage-content-type-compatibility-fix.md)
