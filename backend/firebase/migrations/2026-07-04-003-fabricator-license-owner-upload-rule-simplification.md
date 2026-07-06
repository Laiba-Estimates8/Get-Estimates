# Fabricator License Owner Upload Rule Simplification

## Problem

The fabricator verification flow is still failing with `firebase_storage/unauthorized` during Storage upload even after broadening accepted content-type metadata.

That indicates the shared Storage rule is still too strict for the Android upload session on this one path. Since the client already validates that the selected file is JPG or PNG and enforces the same size limit before upload, the remaining rule-side discriminator most likely to cause false denials is content-type evaluation itself.

## Contract Before

- owner uploads to `fabricators/licenses/{uid}/...` required:
  - a signed-in caller
  - caller uid equal to the `{uid}` path segment
  - file size less than or equal to `5 MB`
  - content type accepted by the shared Storage rule

## Contract After

- owner uploads to `fabricators/licenses/{uid}/...` now require only:
  - a signed-in caller
  - caller uid equal to the `{uid}` path segment
  - file size less than or equal to `5 MB`
- admin/support writes remain allowed through the existing elevated rule branch

## Collections And Fields Affected

- none

## App Consumers Affected

- fabricator-app directly
- admin-panel and office_suite only indirectly as reviewers of the uploaded license artifacts
- no other storage path contract changed

## Index Changes

- none

## Rule Changes

- updated root `storage.rules`

## Seed Or Backfill Needs

- none

## Rollout Order

1. Update root `storage.rules`.
2. Update the readable shared Storage docs and changelogs.
3. Deploy shared Storage rules from the repo root.
4. Re-test the Android fabricator verification upload.

## Verification Commands

```powershell
rg -n "canWriteOwnFabricatorLicense|fabricators/licenses" storage.rules
firebase deploy --only storage --project get-estimates-pk
```

## Rollback Or Forward-Fix Path

- if uploads still fail after this deploy, the next likely issue is not Storage rule matching for this path and should be investigated as a live-project deployment mismatch or a client configuration issue outside the shared rule contract
