# Shared Firebase Compatibility Matrix

## Current Shared Backend Versions

| Contract Area | Version | Notes |
| --- | --- | --- |
| `schema_version` | `2026.08.29.2` | Adds role-scoped Homeowner, Fabricator, and Designer review OTP identities without changing normal delivery |
| `firestore_rules_version` | `2026.08.29.2` | Keeps the derived inspiration feed server-only and allows authenticated story-feed reads |
| `firestore_indexes_version` | `2026.08.29.1` | Adds the inspiration feed status/update ordering index |
| `storage_policy_version` | `2026.07.15.1` | Adds owner-managed image/video story uploads with content-type and size limits |

## App Compatibility Guidance

### Pending September 10 Rollout

- Deploy store verification/recovery functions and root rules before dependent client releases. Deploy `withdrawCatalogListing` before the updated Admin withdrawal client.
- New and old Fabricator clients retain strict receipt ownership validation. A missing legacy `initiatingUid` hint is accepted, but an explicit mismatch or a previously unowned/unbound receipt is rejected.
- Office clients must use the CTO/Admin/Super Admin user-management policy; old HR/Operations administrative writes will be denied after the rules rollout.
- Fabricator/Designer do not gain buyer-project creation. Homeowner creation and professional bidding contracts are unchanged.
- Run the read-only canonical KYC inventory with authorized production credentials and review evidence for flagged users before enabling stricter public projections. Never manufacture approved KYC from legacy profile flags.
- Real store sandbox purchase/restore, webhook delivery, push and physical camera/media checks remain rollout QA; passing emulator tests is not a substitute.

| App | Current Backend Posture | Mirror Files | Minimum Notes |
| --- | --- | --- | --- |
| `homeowner-app` | consumer and publisher of shared stories plus shared identity, bids, support, notifications, gallery, saved estimates | none | paginated home carousel requires inspiration feed contract `2026.08.29.1`; review login uses the role-scoped OTP contract `2026.08.29.2` |
| `fabricator-app` | consumer and publisher of shared stories plus shared identity, bids, support, notifications, gallery, fabricator verification, saved estimates | none | paginated home carousel requires inspiration feed contract `2026.08.29.1`; Fabricator and Designer review logins use distinct role-scoped identities from contract `2026.08.29.2` |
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
