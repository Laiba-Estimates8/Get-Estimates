# Fabricator License Storage Upload Compatibility Hardening

## Problem

The fabricator verification flow is still failing on Android with `firebase_storage/unauthorized` while uploading the company-license image to `fabricators/licenses/{uid}/...`.

The current shared Storage rule already allows owner uploads, but it still assumes Storage upload metadata will always provide a normal image MIME type and it rejects files that land exactly on the 5 MB boundary because the rule used a strict `< 5 MB` comparison while the app validator allows `<= 5 MB`.

## Contract Before

- owner uploads to `fabricators/licenses/{uid}/...` were allowed when:
  - the caller uid matched the `{uid}` path segment or had elevated admin/support access
  - file size was strictly less than `5 MB`
  - content type was any `image/*`

## Contract After

- owner uploads to `fabricators/licenses/{uid}/...` are allowed when:
  - the caller uid matches the `{uid}` path segment or has elevated admin/support access
  - file size is less than or equal to `5 MB`
  - content type is:
    - any `image/*`
    - `application/octet-stream`
    - or omitted by the client upload metadata

## Collections And Fields Affected

- none

## App Consumers Affected

- fabricator-app directly
- admin-panel and office_suite only indirectly as reviewers of uploaded fabricator license artifacts
- no homeowner, website, support, gallery, product, or office messaging storage paths were changed

## Index Changes

- none

## Rule Changes

- updated root `storage.rules`

## Seed Or Backfill Needs

- none

## Rollout Order

1. Update root `storage.rules`.
2. Update the readable shared Storage schema and schema changelog.
3. Deploy shared Storage rules from the repo root.
4. Re-test the Android phone-auth fabricator verification submission flow.

## Verification Commands

```powershell
rg -n "isAllowedFabricatorLicenseContentType|isAllowedFabricatorLicenseSize|fabricators/licenses" storage.rules
firebase deploy --only storage --project get-estimates-pk
```

## Rollback Or Forward-Fix Path

- preferred approach is forward-fix if device-specific uploads still report a different metadata shape
- if uploads still fail after deployment, capture the exact Storage exception details and confirm the live project is using the newly deployed root rule set
