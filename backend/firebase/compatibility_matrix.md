# Shared Firebase Compatibility Matrix

## Current Shared Backend Versions

| Contract Area | Version | Notes |
| --- | --- | --- |
| `schema_version` | `2026.07.23.4` | Adds an authorized salary-log override for attendance-derived break fines |
| `firestore_rules_version` | `2026.07.23.1` | Adds HR/elevated read-only access to server-authored monthly report delivery status |
| `firestore_indexes_version` | `2026.07.08.1` | Matches the city-scoped `bid_projects(homeownerCityNormalized, createdAt desc)` marketplace query |
| `storage_policy_version` | `2026.07.15.1` | Adds owner-managed image/video story uploads with content-type and size limits |

## App Compatibility Guidance

| App | Current Backend Posture | Mirror Files | Minimum Notes |
| --- | --- | --- | --- |
| `homeowner-app` | consumer and publisher of shared stories plus shared identity, bids, support, notifications, gallery, saved estimates | none | stories require backend contract `2026.07.15.1`; app-local Firebase files are bootstrap only |
| `fabricator-app` | consumer and publisher of shared stories plus shared identity, bids, support, notifications, gallery, fabricator verification, saved estimates | none | stories require backend contract `2026.07.15.1`; app-local Firebase files are bootstrap only |
| `office_suite` | consumer of shared identity plus office operations collections | none | monthly reports use `users.email`; browser extension `2.0.35` writes documented late-arrival fine fields; root-only backend governance |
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
