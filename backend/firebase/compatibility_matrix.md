# Shared Firebase Compatibility Matrix

## Current Shared Backend Versions

| Contract Area | Version | Notes |
| --- | --- | --- |
| `schema_version` | `2026.07.03.3` | Adds documented compatibility for fabricator response existence reads and verification-prompt shell behavior |
| `firestore_rules_version` | `2026.07.03.3` | Matches the current root `firestore.rules` baseline after the bid-response existence-read fix |
| `firestore_indexes_version` | `2026.07.03.1` | Matches current root `firestore.indexes.json` baseline |
| `storage_policy_version` | `2026.07.03.1` | Matches current root `storage.rules` baseline |

## App Compatibility Guidance

| App | Current Backend Posture | Mirror Files | Minimum Notes |
| --- | --- | --- | --- |
| `homeowner-app` | consumer of shared identity, bids, support, notifications, gallery, saved estimates | `firestore.rules`, `firestore.indexes.json`, `storage.rules` | must sync mirrors whenever root shared artifacts of the same type change |
| `fabricator-app` | consumer of shared identity, bids, support, notifications, gallery, fabricator verification, saved estimates | `firestore.rules`, `firestore.indexes.json`, `storage.rules` | must sync mirrors whenever root shared artifacts of the same type change |
| `office_suite` | consumer of shared identity plus office operations collections | `firestore.rules`, `firestore.indexes.json` | no storage mirror currently, but storage rules still apply at root |
| `admin-panel` | elevated operator for catalog, support, moderation, social planner, and oversight flows | none currently | root backend review required for any shared rule or index change |
| `website` | consumer of shared public catalog, support entry, newsletter/contact flows, and auth bootstrap | none currently | root backend review required for any shared rule or index change |

## Compatibility Rules

- no console-only schema, rule, or index changes are valid
- every shared backend change must update:
  - root deploy file
  - `backend/firebase/` documentation
  - app mirrors when present
  - changelogs
- breaking contract changes must explicitly document:
  - affected apps
  - minimum compatible app version or branch expectation
  - migration window
  - whether dual-read or dual-write is required

## Local App Bootstrap Compatibility

These remain app-specific and are not version-locked to the shared schema document:

- `firebase_options.dart`
- Android `google-services.json`
- iOS `GoogleService-Info.plist`
- app-local web environment bootstrap
- package ids, bundle ids, and platform capabilities
