# Fabricator Marketplace List Rule Branch Separation

Date: 2026-07-08

## Scope

- Root Firestore rules for `bid_projects` list access
- Shared backend docs and changelogs

## Problem

The fabricator submitted-bids stream was already clean, but the marketplace list query:

- `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)`

was still returning `PERMISSION_DENIED` in runtime logs.

At this point the likely remaining issue was not the caller helper itself, but the mixed rule shape: one `allow list` branch combined document-scoped homeowner access and caller-scoped fabricator marketplace access under the same `OR`.

## Change

- Split `bid_projects` list access into three explicit branches:
  - elevated staff / project admins / super admins
  - homeowner owner list access
  - approved fabricator marketplace caller access
- Kept direct `allow get` unchanged on `canReadBidProject(...)`

## Security Notes

- Permissions are not broadened here; the same access categories remain, but are expressed as separate list rules
- Direct single-project access and response workflows still keep the stricter city-plus-trade controls
- This targets Firestore query-rule evaluation shape, not business eligibility

## Deploy / Verification Plan

1. Deploy root Firestore rules.
2. Re-test the fabricator open bid listing route with the same runtime account.
3. Confirm the city-scoped `bid_projects` query stops returning `PERMISSION_DENIED`.
4. Confirm homeowner-owned project listing and elevated staff list access still behave as before.

## Rollback

Collapse the separated list branches back into one combined `allow list` expression if production verification shows no behavior change and you prefer the previous compact form.
