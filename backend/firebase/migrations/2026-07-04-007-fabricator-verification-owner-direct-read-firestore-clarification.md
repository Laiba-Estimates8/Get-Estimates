# 2026-07-04-007 - Fabricator Verification Owner Direct-Read Firestore Clarification

## Summary

Clarified the shared Firestore contract for fabricator verification so signed-in fabricators can perform direct document reads on their own `fabricators/{uid}` and `fabricators_verification/{uid}` records without inheriting broader collection listing access, and hardened the fabricator app so pre-write existence checks do not abort the submission flow when those reads are denied.

## Changes

- split shared access for:
  - `fabricators/{uid}`
  - `fabricators_verification/{uid}`
- allowed owner `get` access on those exact document paths
- restricted `list` access on those collections to admin and office review roles only
- updated the fabricator app verification repository so Firestore existence prefetch checks:
  - emit explicit debug logs
  - continue submission when read access is denied
  - add `createdAt` only when the document is positively known to be missing

## Cross-App Impact

- `apps/fabricator-app`:
  - verification submission no longer hard-fails when Firestore blocks the document existence prefetch
- `apps/admin-panel`:
  - review and directory listing behavior stays unchanged
- `apps/office_suite`:
  - review and operations listing behavior stays unchanged
- `apps/homeowner-app`:
  - no behavior change
- `apps/website`:
  - no behavior change

## Deployment Notes

- deploy the root `firestore.rules`
- no Firestore index deployment is required
- no Storage rule deployment is required in this slice

## Verification Notes

- latest runtime logs already confirm:
  - primary fabricator license upload path still falls back
  - fallback upload to `support/{uid}/fabricator_verification/...` succeeds
  - the next failing operations are Firestore reads on `fabricators/{uid}` and `fabricators_verification/{uid}` before the write phase
- after deployment, the next verification run should be checked for:
  - `[FabricatorVerification][Firestore][prefetch-success]` or `[prefetch-failure]`
  - `[FabricatorVerification][Firestore][write-success] label=fabricator_profile`
  - `[FabricatorVerification][Firestore][write-success] label=fabricator_verification`
  - `[FabricatorVerification][Firestore][write-success] label=user_profile`
