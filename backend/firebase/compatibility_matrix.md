# Shared Firebase Compatibility Matrix

## Current Shared Backend Versions

| Contract Area | Version | Notes |
| --- | --- | --- |
| `schema_version` | `2026.07.13.3` | Adds `startedOn` to the Fabricator `past_projects` profile showcase contract and keeps the profile-photo storage contract active |
| `firestore_rules_version` | `2026.07.13.2` | Allows signed-in fabricators to manage their own `fabricators/{uid}/past_projects/{projectId}` documents including `startedOn`, with elevated operational oversight retained |
| `firestore_indexes_version` | `2026.07.08.1` | Matches the city-scoped `bid_projects(homeownerCityNormalized, createdAt desc)` marketplace query |
| `storage_policy_version` | `2026.07.13.2` | Allows owner-managed Fabricator profile-photo uploads under `fabricators/profile_photos/{uid}/{fileName}` in addition to the past-project image path |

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
