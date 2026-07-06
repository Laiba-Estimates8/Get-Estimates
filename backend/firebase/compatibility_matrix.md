# Shared Firebase Compatibility Matrix

## Current Shared Backend Versions

| Contract Area | Version | Notes |
| --- | --- | --- |
| `schema_version` | `2026.07.05.1` | Adds the shared public/admin `blog_posts` contract and admin-panel publisher access compatibility |
| `firestore_rules_version` | `2026.07.05.1` | Allows published website blog reads and admin-panel profile based blog draft/publish management |
| `firestore_indexes_version` | `2026.07.03.1` | Matches current root `firestore.indexes.json` baseline |
| `storage_policy_version` | `2026.07.04.3` | Matches the current root `storage.rules` baseline after fabricator license owner-upload simplification |

## App Compatibility Guidance

| App | Current Backend Posture | Mirror Files | Minimum Notes |
| --- | --- | --- | --- |
| `homeowner-app` | consumer of shared identity, bids, support, notifications, gallery, saved estimates | none | root-only backend governance; app-local Firebase files are bootstrap only |
| `fabricator-app` | consumer of shared identity, bids, support, notifications, gallery, fabricator verification, saved estimates | none | root-only backend governance; app-local Firebase files are bootstrap only |
| `office_suite` | consumer of shared identity plus office operations collections | none | root-only backend governance; storage rules still apply from root |
| `admin-panel` | elevated operator for catalog, support, moderation, social planner, and oversight flows | none currently | root backend review required for any shared rule or index change |
| `website` | consumer of shared public catalog, support entry, newsletter/contact flows, and auth bootstrap | none currently | root backend review required for any shared rule or index change |

## Compatibility Rules

- no console-only schema, rule, or index changes are valid
- every shared backend change must update:
  - root deploy file
  - `backend/firebase/` documentation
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
