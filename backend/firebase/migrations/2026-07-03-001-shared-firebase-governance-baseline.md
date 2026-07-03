# 2026-07-03-001 Shared Firebase Governance Baseline

## Problem

The repo had operational root Firebase files and a governance note, but it did not yet have a complete versioned backend contract tree that every app could reference for schema, security, indexes, migration workflow, and app-specific backend change rules.

## Contract Before

- root deploy files existed
- app README guidance existed
- mirror governance existed in `docs/firebase-governance.md`
- no versioned `backend/firebase/` source-of-truth tree existed

## Contract After

- root deploy files remain the deployment authority
- `backend/firebase/` now documents schema, storage paths, security model, index catalog, compatibility, and migration workflow
- each app now has a backend migration-rules summary under `backend/firebase/apps/`

## Collections And Fields Affected

- no Firestore document fields were changed
- no collections were added, renamed, or removed
- documented current shared collections only

## App Consumers Affected

- homeowner-app
- fabricator-app
- admin-panel
- office_suite
- website

## Index Changes

- no deployable index changes
- documented current root composite indexes only

## Rule Changes

- no Firestore or Storage rule behavior changes
- documented current rule behavior only

## Seed Or Backfill Needs

- none

## Rollout Order

1. add backend contract tree
2. align root and app README guidance
3. align governance docs and rule workflow docs
4. record changelogs

## Verification Commands

Suggested documentation verification commands:

```powershell
rg -n "backend/firebase" README.md docs apps/*/README.md agent-rules-skills
rg -n "match /" firestore.rules
Get-Content -Raw firestore.indexes.json
Get-Content -Raw storage.rules
```

## Rollback Or Forward-Fix

- rollback is documentation-only: remove `backend/firebase/` and restore previous README/rule-doc guidance
- preferred approach is forward-fix if any documented collection ownership, mirror mapping, or app guidance needs correction
