# 2026-07-08 - Fabricator Same-Phone Identity Rule Compatibility

## Summary

Broadened the shared fabricator identity rule helper so canonical same-phone sessions can still access fabricator bid flows when the shared `users/{uid}` role document is not yet exclusively fabricator-shaped.

## Problem

- the fabricator app can reuse an existing canonical uid from a homeowner-first account during same-phone sign-in
- Firestore bid access still identified a fabricator mainly through `users/{uid}.role` or `users/{uid}.roles[]`
- valid fabricator sessions were therefore denied on `bid_projects` list queries even though the same uid already owned `fabricators/{uid}` or `fabricators_verification/{uid}`

## Shared Contract Changes

- `isFabricatorAppUser()` now accepts any signed-in caller who:
  - has the shared fabricator role in `users/{uid}`
  - or owns `fabricators/{uid}`
  - or owns `fabricators_verification/{uid}`

## App Impact

- `apps/fabricator-app`
  - live bid listings can succeed for canonical same-phone fabricator sessions after the rules deploy
  - submitted projects now load from the fabricator's own `responses` collection-group stream instead of relying on a broad `bid_projects` collection list

## Verification Notes

- requires a root Firestore rules deploy before the live marketplace listing query can recover in deployed environments
- the submitted-projects repository change was analyzer-verified in the fabricator app

## Follow-Up

1. Deploy the updated root Firestore rules.
2. Re-test both `Bid on Estimates` and `My Projects` using a canonical same-phone fabricator account.
