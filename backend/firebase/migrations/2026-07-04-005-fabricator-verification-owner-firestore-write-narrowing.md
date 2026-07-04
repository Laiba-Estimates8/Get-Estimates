# 2026-07-04-005 - Fabricator Verification Owner Firestore Write Narrowing

## Summary

Allows a signed-in fabricator to submit only the verification-related fields needed for their own vendor profile and verification record while keeping approval authority outside the owner-controlled client flow.

## Scope

- Root `firestore.rules`
- Shared Firestore contract for:
  - `fabricators/{uid}`
  - `fabricators_verification/{uid}`

## Change

Added explicit owner-write validation helpers for:

- `fabricators/{uid}`
- `fabricators_verification/{uid}`

These helpers require:

- signed-in caller
- caller uid equal to the document id
- caller-owned identity fields (`uid`, `fabricatorId`) aligned with the auth uid where applicable
- only the expected verification-submission keys
- verification status values limited to submission states rather than approval states
- `fabricatorType` limited to the shared trade-type set when present

## Why

Live production logs now show:

- the fabricator is signed in correctly
- the fallback Storage upload to `support/{uid}/fabricator_verification/...` succeeds
- Firestore then rejects `fabricators/{uid}` with `PERMISSION_DENIED`

The shared Firestore contract needed a narrow owner-verification write rule so the client can submit verification data without gaining the ability to self-approve or write unrelated vendor-review fields.

## Cross-App Impact

- No Firestore index changed
- No homeowner-only collection permission changed
- No website-only permission changed
- Admin/support and office review access remain in place for fabricator review workflows

## Deployment Note

Deploy from the repo root so the root-authoritative shared Firestore rules remain the only production source of truth.
