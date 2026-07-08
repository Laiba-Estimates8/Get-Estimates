# Fabricator Marketplace Identity Simplification

Date: 2026-07-08

## Scope

- Root Firestore rules for fabricator marketplace list access
- Shared backend documentation and changelogs

## Problem

The only remaining bid-flow denial in runtime logs was:

- `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)` -> `PERMISSION_DENIED`

At the same time:

- `users/{uid}` auth checks were succeeding
- `collectionGroup(responses).where(vendorId).orderBy(createdAt desc)` was already fixed

This pointed to marketplace identity matching being overly fussy compared with the account shapes already working elsewhere in the fabricator flow.

## Change

- Simplified `currentUserHasApprovedFabricatorMarketplaceAccess()` so it now accepts:
  - caller-owned `fabricators/{uid}`
  - caller-owned `fabricators_verification/{uid}`
  - or approved account / verification fields on `users/{uid}`
- Removed dependence on shared role parsing for marketplace discovery

## Security Notes

- This remains limited to signed-in callers with owned fabricator documents or approved shared status fields
- Direct single-project access and response workflows still keep the stricter city-plus-trade checks
- The goal here is to unblock marketplace discovery with the smallest identity check that matches the live fabricator account model

## Deploy / Verification Plan

1. Deploy root Firestore rules.
2. Re-test the bids marketplace route for the same uid in the runtime log.
3. Confirm `watch_open_bid_listings` stops returning `PERMISSION_DENIED`.

## Rollback

Restore the previous marketplace helper if this simplification broadens visibility more than intended during verification.
