# 2026-07-08 - Bid Project City Scoping

## Summary

Aligned the shared bid-project contract so homeowner marketplace posts carry a normalized city value and fabricator access can be scoped to the same city at both the query and direct-document levels.

## Problem

- fabricator marketplace access was scoped by trade taxonomy only
- a Lahore fabricator could still fetch homeowner bid-project listings from another city
- direct bid-project and response access did not enforce same-city matching after a project id was known

## Shared Contract Changes

- `bid_projects/{projectId}` now documents:
  - `homeownerCity`
  - `homeownerCityNormalized`
- root Firestore rules now require fabricator direct bid-project reads and bid-response reads/writes to match:
  - shared trade taxonomy
  - homeowner city versus fabricator city
- root Firestore indexes now include:
  - `bid_projects(homeownerCityNormalized asc, createdAt desc)`

## App Impact

- `apps/homeowner-app`
  - homeowner marketplace posting now stamps the homeowner city onto each new `bid_projects` document
- `apps/fabricator-app`
  - marketplace listing query can filter by the signed-in fabricator city
  - direct project context loading and bid submission now reject cross-city access

## Verification Notes

- requires Firestore index deployment before the new city-filtered fabricator marketplace query will work in Firebase-hosted environments
- existing older `bid_projects` documents without the new city field may need a backfill if they must appear in the new city-filtered listing query

## Follow-Up

1. Deploy the updated root Firestore rules and indexes.
2. Backfill `homeownerCityNormalized` on existing live `bid_projects` if historical open listings still need marketplace visibility.
