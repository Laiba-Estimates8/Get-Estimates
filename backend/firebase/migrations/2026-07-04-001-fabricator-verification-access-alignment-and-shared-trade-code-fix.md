# Fabricator Verification Access Alignment And Shared Trade-Code Fix

## Problem

The shared Firestore rules still mapped `fabricatedWorkCategoryCode` values using an older contract than the current homeowner and fabricator apps. That mismatch did not block the verification form write itself, but it could misclassify newly verified fabricators when shared bid-access rules derived trade type from the submitted work-category code.

At the same time, the readable Storage schema doc still described the old exact-MIME restriction even though the root Storage rule had already been relaxed to allow any `image/*` content type for fabricator license uploads.

## Contract Before

- `tradeTypeFromFabricatedWorkCategoryCode(...)` in root `firestore.rules` interpreted:
  - `FWC-1` as `iron_steel`
  - `FWC-2` as `aluminum_upvc`
  - `FWC-3` as `ceilings`
  - no mapping for `FWC-4`
- valid shared fabricator trade types in rules did not include `wood`
- the readable Storage schema doc still listed only `image/jpeg` and `image/png` for `fabricators/licenses/{uid}/**`

## Contract After

- root `firestore.rules` now interprets:
  - `FWC-1` as `aluminum_upvc`
  - `FWC-2` as `iron_steel`
  - `FWC-3` as `wood`
  - `FWC-4` as `ceilings`
- `wood` is now a valid shared fabricator trade type in root Firestore rules
- the readable Storage schema doc now matches the deployed intent: `fabricators/licenses/{uid}/**` accepts any `image/*` content type, subject to the same size limit

## Collections And Fields Affected

- no collection schema shape changed
- shared rule evaluation that derives access from:
  - `users/{uid}.fabricatedWorkCategoryCode`
  - `users/{uid}.workCategoryCode`
  - `users/{uid}.fabricatorType`
  - `bid_projects/{projectId}.fabricatedWorkCategoryCode`
  - `bid_projects/{projectId}.workCategoryCode`
  - `bid_projects/{projectId}.fabricatorType`

## App Consumers Affected

- fabricator-app
- homeowner-app
- office_suite indirectly through shared bid and verification oversight
- admin-panel and website were reviewed and do not require code or index changes for this slice

## Index Changes

- none

## Rule Changes

- updated root `firestore.rules`
- no new `storage.rules` logic change was needed in this slice; the live repo rule was already correct

## Seed Or Backfill Needs

- none

## Rollout Order

1. Update root `firestore.rules`.
2. Refresh the readable shared backend docs.
3. Deploy shared Firestore and Storage rules from the repo root.
4. Re-test the fabricator verification submission flow with phone-auth onboarding.

## Verification Commands

```powershell
rg -n "isFabricatorTradeType|tradeTypeFromFabricatedWorkCategoryCode" firestore.rules
firebase deploy --only firestore:rules,storage --project get-estimates-pk
```

## Rollback Or Forward-Fix Path

- preferred approach is forward-fix if another shared bid-access edge case appears for newer category codes
- if submission still fails after rules deployment, inspect live app-side error output for App Check, quota, or non-rule Storage failures before tightening shared rules again
