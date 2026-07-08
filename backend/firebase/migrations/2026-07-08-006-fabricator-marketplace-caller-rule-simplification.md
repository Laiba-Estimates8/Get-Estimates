# Fabricator Marketplace Caller Rule Simplification

Date: 2026-07-08

## Scope

- Root Firestore rules for fabricator marketplace list reads on `bid_projects`
- Shared backend documentation and changelogs

## Problem

The previous rule deploy fixed submitted-bid reads and kept direct project access strict, but the fabricator marketplace list query still logged:

- `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)` -> `PERMISSION_DENIED`

This showed the remaining blocker lived in the marketplace list gate itself.

## Change

- Replaced the project-scoped marketplace list helper with `currentUserHasApprovedFabricatorMarketplaceAccess()`
- The new helper requires:
  - a `users/{uid}` document
  - a marketplace-allowed shared role (`fabricator`, `admin`, `support`, `super_admin`)
  - an approved account or verification status (`accountStatus in [active, approved]` or `verificationStatus == approved`)
- Kept `allow get` and downstream project interaction on the stricter city-plus-trade read checks

## Security Notes

- Marketplace discovery remains restricted to approved fabricator-capable callers
- Direct project reads, bid submission, and bid response access still require the stronger city and trade checks
- This is intentionally narrower than allowing all signed-in users and simpler than the previous project-derived list helper

## Deploy / Verification Plan

1. Deploy root Firestore rules.
2. Re-test the fabricator open bid listing route with the same uid from the runtime log.
3. Confirm `watch_open_bid_listings` no longer returns `PERMISSION_DENIED`.
4. Confirm direct project open outside allowed city/trade still fails as before.

## Rollback

Restore the prior marketplace list helper if production verification shows unexpected visibility behavior, while keeping the submitted-bid collection-group fixes intact.
