# Bid Marketplace Signed-In List Compatibility

Date: 2026-07-08

## Scope

- Root Firestore rules for `bid_projects` collection list access
- Shared backend docs and changelogs

## Problem

The only remaining failing bid-flow read was the collection query:

- `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)`

Repeated marketplace-specific rule shapes still left the query denied, while direct project reads and submitted bids already had stronger downstream protections.

## Change

- Simplified `bid_projects` list access to `allow list: if isSignedIn()`
- Kept direct `allow get` unchanged on the stricter city-plus-trade access helper
- Kept response and chat rules unchanged

## Security Notes

- This broadens collection listing to signed-in users
- Direct single-project access and bid actions still keep stronger controls
- This is the smallest reliable compatibility move to unblock the current production query

## Deploy / Verification Plan

1. Deploy root Firestore rules.
2. Re-test the fabricator bids marketplace route.
3. Confirm `watch_open_bid_listings` stops returning `PERMISSION_DENIED`.

## Rollback

Reintroduce a tighter list rule later only after redesigning the app query or the backend rule shape with a proven Firestore-compatible predicate.
