# Fabricator Marketplace Listing Rule Alignment

Date: 2026-07-08

## Scope

- Root Firestore rules for `bid_projects` marketplace list reads
- Shared backend contract documentation and changelogs

## Problem

After the submitted-bids collection-group rule fix was deployed, live fabricator logs showed:

- `collectionGroup(responses).where(vendorId).orderBy(createdAt desc)` succeeded and returned an empty result when the vendor had no submitted bids
- `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)` still failed with `PERMISSION_DENIED`

The fabricator app currently loads marketplace candidates by city first and then filters trade compatibility client-side before allowing deeper project interaction.

## Change

- Added `canListBidProjectMarketplace(project)` to the root rules
- Updated `bid_projects` `allow list` so fabricator marketplace reads require:
  - a recognized fabricator caller
  - a city match between caller and homeowner project
- Kept direct `allow get` under `canReadBidProject(project)`, which still requires both city and trade compatibility

## Security Notes

- This reduces marketplace list access from the earlier broad "any recognized fabricator caller" branch to city-scoped list access
- Direct project reads, bid response writes, and project-context loads remain protected by the stricter city-plus-trade checks
- The app still filters non-matching trades client-side before presenting actionable bid cards

## Deploy / Verification Plan

1. Deploy root Firestore rules from the repo root.
2. Re-test the fabricator projects/bids marketplace route with the same uid and city from the runtime log.
3. Confirm `watch_open_bid_listings` no longer returns `PERMISSION_DENIED`.
4. Confirm direct project open and bid submission still reject projects outside the vendor trade or city.

## Rollback

Remove `canListBidProjectMarketplace(project)` and restore the prior `bid_projects` fabricator list branch if production verification shows unexpected marketplace visibility changes.
