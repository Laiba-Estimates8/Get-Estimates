# Fabricator Bid Query Permission Compatibility

Date: 2026-07-08

## Scope

- Root Firestore rules for fabricator bid marketplace and submitted-bid reads
- Shared backend contract documentation for `bid_projects/{projectId}/responses`
- Fabricator and root changelog entries

## Problem

Live fabricator logs showed Firestore permission failures on these app-owned reads:

- `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)`
- `collectionGroup(responses).where(vendorId).orderBy(createdAt desc)`
- `collectionGroup(vendor_chats).where(vendorId)`

The second query is the submitted-projects stream. The third query is the fabricator bid-chat summary stream. Both are intentionally owner-scoped by `vendorId`, but collection-group queries need a rule path that can prove access across every matching subcollection.

## Change

- Added an owner-only recursive `responses` collection-group list rule that allows a signed-in user to list only response documents whose `vendorId` equals `request.auth.uid`
- Added an owner-only recursive `vendor_chats` collection-group list rule that allows a signed-in user to list only chat roots whose document id and stored `vendorId` equal `request.auth.uid`
- Reordered `isFabricatorAppUser()` so caller-owned `fabricators/{uid}` and `fabricators_verification/{uid}` documents are accepted before evaluating the shared `users/{uid}` role fields

## Security Notes

- The new collection-group rule grants `list` only, not direct writes
- The response rule requires `resource.data.vendorId` to be a string equal to the caller uid
- The vendor-chat rule requires both `{vendorId}` and `resource.data.vendorId` to equal the caller uid
- Direct bid project reads and response creates still keep the existing city, taxonomy, owner, and elevated-staff checks

## Deploy / Verification Plan

1. Deploy root Firestore rules from the repo root.
2. Re-test the fabricator `Bid on Estimates` screen for the failing uid and city from the runtime log.
3. Re-test fabricator `My Projects` so the submitted-bids collection-group stream no longer reports `PERMISSION_DENIED`.
4. Re-test fabricator bid-chat summaries so the vendor-owned chat collection-group stream can load after the submitted-bids stream is fixed.
5. If the city-scoped marketplace query still denies after deploy, capture the caller uid plus sanitized `users/{uid}`, `fabricators/{uid}`, and `fabricators_verification/{uid}` field names for the next compatibility pass.

## Rollback

Remove the recursive `responses` and `vendor_chats` collection-group list rules and restore the prior `isFabricatorAppUser()` ordering if production verification shows unexpected broad access. No schema or index rollback is required.
