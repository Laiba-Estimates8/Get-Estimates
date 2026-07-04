# 2026-07-04-006 - Fabricator Verification Merge-Update Firestore Compatibility

## Summary

Adjusted the shared Firestore contract for fabricator verification so owner-scoped merge writes to `fabricators/{uid}` and `fabricators_verification/{uid}` validate only the verification fields changed by the fabricator app, rather than failing when the existing shared document already contains additional admin-managed or legacy fields.

## Changes

- split owner verification writes into separate create and update checks for:
  - `fabricators/{uid}`
  - `fabricators_verification/{uid}`
- changed update validation from whole-document key allowlisting to `diff(resource.data).changedKeys()` allowlisting for the owner verification field subset
- kept `createdAt` create-only in the owner verification flow so re-submissions preserve the original document creation timestamp
- aligned the fabricator app repository to fetch the current document state and include `createdAt` only when the target Firestore document does not already exist

## Cross-App Impact

- `apps/fabricator-app`:
  - verification submissions and re-submissions can merge into existing shared fabricator documents without false permission denials
- `apps/admin-panel`:
  - no approval or reviewer write scope changed
- `apps/office_suite`:
  - no review or operations write scope changed
- `apps/homeowner-app`:
  - no behavior change
- `apps/website`:
  - no behavior change

## Deployment Notes

- deploy the root `firestore.rules` after this migration
- no Firestore index deployment is required
- no Storage rule deployment is required in this slice

## Verification Notes

- latest live logs already confirm:
  - primary fabricator license upload path still falls back
  - fallback upload to `support/{uid}/fabricator_verification/...` succeeds
  - the remaining denial occurs on the merge write to `fabricators/{uid}`
- after deployment, the next verification run should be checked for:
  - `[FabricatorVerification][Firestore][write-success] label=fabricator_profile`
  - `[FabricatorVerification][Firestore][write-success] label=fabricator_verification`
  - `[FabricatorVerification][Firestore][write-success] label=user_profile`
