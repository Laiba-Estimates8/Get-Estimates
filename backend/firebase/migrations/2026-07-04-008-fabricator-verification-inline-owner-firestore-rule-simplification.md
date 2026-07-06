# 2026-07-04-008 - Fabricator Verification Inline Owner Firestore Rule Simplification

## Summary

Flattened the shared Firestore verification rules for `fabricators/{uid}` and `fabricators_verification/{uid}` into direct owner predicates after live production logs continued to deny owner reads and owner writes on those exact paths even though the signed-in uid matched the document id.

## Changes

- replaced helper-based owner checks inside:
  - `fabricators/{uid}`
  - `fabricators_verification/{uid}`
- inlined direct owner `get` access for the matched uid
- inlined direct owner `create` and `update` validation for the known verification payload fields
- kept `list` restricted to admin and office review roles
- used `diff(resource.data).affectedKeys()` for owner updates so merge writes are validated only against changed verification-owned fields

## Cross-App Impact

- `apps/fabricator-app`:
  - verification submission now targets the smallest possible Firestore rule surface for its owner documents
- `apps/admin-panel`:
  - admin review access remains unchanged
- `apps/office_suite`:
  - office review access remains unchanged
- `apps/homeowner-app`:
  - no behavior change
- `apps/website`:
  - no behavior change

## Deployment Notes

- deploy the root `firestore.rules`
- no Firestore index deployment is required
- no Storage rule deployment is required in this slice

## Verification Notes

- latest live logs already confirm:
  - primary Storage upload to `fabricators/licenses/{uid}/...` succeeds
  - the remaining failures are Firestore owner `get` and owner `set` on `fabricators/{uid}` and `fabricators_verification/{uid}`
- after deployment, the next verification run should be checked for:
  - `[FabricatorVerification][Firestore][prefetch-success]` or absence of prefetch denial
  - `[FabricatorVerification][Firestore][write-success] label=fabricator_profile`
  - `[FabricatorVerification][Firestore][write-success] label=fabricator_verification`
  - `[FabricatorVerification][Firestore][write-success] label=user_profile`
