# 2026-07-04-009 - Canonical Phone Identity Stabilization

## Summary

Stabilize public phone-auth identity on the existing shared GetEstimates collections without redesigning the schema.

Shared collections kept in place:

- `users/{uid}`
- `fabricators/{uid}`
- `fabricators_verification/{uid}`
- `phone_account_index/{phoneE164}`

## Problem

The production project already contains duplicate `users/{uid}` records for the same phone number, and the fabricator app was still trusting a fresh client-side phone-auth session as identity truth. That allowed the same verified phone to drift into multiple Firestore identities and broke the homeowner-plus-fabricator same-phone journey.

## Change

- expanded the shared callable in `functions/src/otp_auth.ts`
- continued to trust only the verified Firebase Auth phone from `context.auth`
- used `phone_account_index/{phoneE164}` as the canonical uniqueness lock
- preserved the existing `users/{uid}.role` field for backward compatibility
- merged additive public access through `users/{uid}.roles[]`
- added a fabricator-specific resolver path that can:
  - create a canonical phone-backed uid for a new fabricator phone session
  - reuse an existing homeowner uid when the same phone later enters the fabricator app
  - reject known conflicting duplicate sessions instead of creating another Firestore identity

## Scope

Included in this phase:

- shared callable contract
- homeowner caller alignment
- fabricator caller alignment
- multi-role read compatibility inside the fabricator app

Explicitly excluded in this phase:

- schema redesign
- production duplicate auto-merge
- production duplicate auto-delete
- office/admin account model changes
- Firestore rule rewrites
- Firestore index changes
- Storage policy changes

## Cross-App Impact

- Homeowner app keeps its callable-based OTP finalization flow and now sends `requestedRole: homeOwner`
- Fabricator app now finalizes OTP through the shared callable before treating the session as a valid fabricator identity
- Office suite, admin-panel, and website flows were audited for phone-query identity resolution and were left unchanged in this slice

## Verification

- `npm run build` in `functions`
- `npm run build` in `apps/homeowner-app/apps/functions`
- `dart analyze lib/core/auth/otp_auth_resolution.dart` in `apps/homeowner-app`
- targeted `dart analyze` on the touched fabricator auth, role-policy, and verification files

## Follow-Up

- deploy the updated shared Cloud Function
- validate clean new fabricator phone flow
- validate existing homeowner phone entering the fabricator app
- keep production duplicate cleanup as a separate audit-led phase
