# Bid Marketplace Data-Only List Rule

Date: 2026-07-08

## Scope

- Root Firestore rules for `bid_projects` marketplace list access
- Shared backend docs and changelogs

## Problem

The only bid-flow read still failing in runtime logs was:

- `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)`

By this point the caller identity path and submitted-bid reads were already working, which strongly suggested the remaining issue was the query-evaluation shape of the marketplace list rule itself.

## Change

- Replaced the fabricator marketplace caller helper in the `bid_projects` list branch with a data-only predicate:
  - `project.homeownerCityNormalized is string && project.homeownerCityNormalized != ''`
- Kept homeowner-owner list access and elevated staff list access as separate branches
- Left direct single-project access unchanged on the stricter city-plus-trade checks

## Security Notes

- This keeps the marketplace surface limited to documents that are explicitly city-scoped for marketplace discovery
- Direct project open and bid-response paths still use the stricter per-project access rules
- The goal is to make the collection query pass without broadening direct document access

## Deploy / Verification Plan

1. Deploy root Firestore rules.
2. Re-test the fabricator bids marketplace route.
3. Confirm `watch_open_bid_listings` stops returning `PERMISSION_DENIED`.

## Rollback

Restore the previous marketplace helper if the team decides to reintroduce caller-specific gating at list time, but only after redesigning it to avoid query-time document lookups.
