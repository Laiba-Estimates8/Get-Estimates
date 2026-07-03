# Fabricator Verification Storage Content-Type Compatibility Fix

## Problem

The fabricator verification flow was failing during company-license upload with Firebase Storage `403 Permission denied`, even though the user was signed in and the upload target path was the caller's own verification-license folder.

## Contract Before

- `fabricators/licenses/{uid}/...` uploads were allowed only when:
  - the caller was the same signed-in user or an admin-capable role
  - file size was below the verification-license limit
  - `request.resource.contentType` matched exactly `image/jpeg` or `image/png`

## Contract After

- `fabricators/licenses/{uid}/...` uploads are allowed when:
  - the caller is the same signed-in user or an admin-capable role
  - file size stays below the verification-license limit
  - `request.resource.contentType` is any `image/*` value

## Collections And Fields Affected

- none

## App Consumers Affected

- fabricator-app
- admin-panel or office/admin reviewers indirectly, because the verification upload path is part of the shared vendor onboarding flow

## Index Changes

- none

## Rule Changes

- updated root `storage.rules`

## Seed Or Backfill Needs

- none

## Rollout Order

1. Update root `storage.rules`.
2. Update shared backend versioning docs and changelogs.
3. Deploy Storage rules from the repo root.
4. Re-test fabricator verification submission on device.

## Verification Commands

```powershell
Get-Content storage.rules
rg -n "fabricators/licenses|image/.*" storage.rules
```

## Rollback Or Forward-Fix Path

- preferred approach is forward-fix if another MIME variant still needs explicit support
- if App Check enforcement is later identified as the remaining blocker, address that as a separate backend or app-configuration slice instead of tightening this Storage rule again
