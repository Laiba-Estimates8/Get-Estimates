# 2026-07-10-001 - Single Work-Category Code Contract

## Summary

Aligned the shared fabricator trade-routing contract on one authoritative field: `workCategoryCode`.

## Why

- fabricator verification updates were writing the same category meaning into multiple fields
- homeowner bid posts were also duplicating the same routing value
- duplicated fields were slowing updates and creating mismatch risk across apps and backend rules

## Shared Contract

Authoritative stored field:

- `workCategoryCode`

Allowed values:

- `FWC-1`
- `FWC-2`
- `FWC-3`
- `FWC-4`

Derived-only values:

- labels such as `Aluminum, uPVC & Glass`
- internal trade-type aliases such as `aluminum_upvc`

## Files Updated

- root Firestore rules now match fabricators and bid projects through `workCategoryCode`
- fabricator app verification writes now persist `workCategoryCode` only
- homeowner bid-project creation now persists `workCategoryCode` only
- shared Firebase Functions taxonomy helpers now backfill `workCategoryCode` for legacy bid projects

## Compatibility

- legacy reads still tolerate older `fabricatedWorkCategoryCode` and `fabricatorType` shapes where needed
- new writes should not persist legacy mirror fields

## Follow-Up

- run the bid-project backfill for older marketplace rows that still lack `workCategoryCode`
- remove legacy fallback reads after old data has been cleaned
