# 2026-07-08 - Fabricator Bid Rule Fallbacks For Legacy Account Shapes

## Summary

Broadened the shared bid-access rule helpers so fabricator listing and project reads tolerate partially-migrated shared account shapes that still exist in the live same-phone environment.

## Problem

- the fabricator app can already classify some callers as valid fabricators through merged public roles, account status, verification status, and fabricator profile data
- the root Firestore bid helpers were still stricter and could reject the same caller on `bid_projects` queries
- some live users therefore reached the fabricator shell successfully but still hit `PERMISSION_DENIED` on `Bid on Estimates`

## Shared Contract Changes

- `isFabricatorAppUser()` now also accepts shared user records with fabricator-oriented status and trade markers:
  - `accountStatus`
  - `verificationStatus`
  - `fabricatorType`
  - `workCategoryCode`
  - `fabricatedWorkCategoryCode`
- bid trade and city helpers now fall back to `fabricators/{uid}` when the shared `users/{uid}` record is missing the needed trade or city fields

## App Impact

- `apps/fabricator-app`
  - live bid listings should now read successfully for more legacy/canonical account shapes after the rules deploy
  - direct bid-project loads and submitted-project hydration keep using the same city and trade checks, but with better backend data fallbacks

## Verification Notes

- requires a root Firestore rules deploy before the change can affect the running app
- no new index is required in this slice

## Follow-Up

1. Deploy the updated root Firestore rules.
2. Re-test `Bid on Estimates` and `My Projects` with the same live fabricator uid that was still failing after the previous rules pass.
