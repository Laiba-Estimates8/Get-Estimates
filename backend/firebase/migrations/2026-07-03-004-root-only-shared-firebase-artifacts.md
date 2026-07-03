# Root-Only Shared Firebase Artifacts

## Problem

Shared Firebase rules, indexes, and storage policy were duplicated inside multiple app folders as mirrors. That created unnecessary drift risk and forced every shared backend slice to do extra mirror-sync work.

## Contract Before

- root deploy files were already the operational shared backend authority
- app folders also carried mirrored copies of:
  - `firestore.rules`
  - `firestore.indexes.json`
  - `storage.rules`
- governance docs instructed contributors to sync those mirrors in the same slice

## Contract After

- root deploy files remain the only operational shared backend authority
- app-level shared mirrors for rules, indexes, and storage policy are removed
- app-local Firebase files remain allowed only for bootstrap, platform wiring, or hosting/deployment shape

## Collections And Fields Affected

- none

## App Consumers Affected

- homeowner-app
- fabricator-app
- office_suite
- admin-panel
- website

## Index Changes

- none to live index definitions
- governance changed so `firestore.indexes.json` is root-only

## Rule Changes

- none to live Firestore or Storage rule content
- governance changed so `firestore.rules` and `storage.rules` are root-only

## Seed Or Backfill Needs

- none

## Rollout Order

1. Delete app-level mirrored shared Firebase artifacts.
2. Update shared governance docs and per-app migration rules.
3. Update app README guidance and changelogs.

## Verification Commands

```powershell
Get-ChildItem apps -Recurse -File | Where-Object { $_.Name -in @('firestore.rules','firestore.indexes.json','storage.rules') }
rg -n "mirror|mirrored|sync this app's mirrored|app-level mirror" README.md docs/firebase-governance.md backend/firebase apps/*/README.md
```

## Rollback Or Forward-Fix Path

- preferred approach is forward-fix if a tool or workflow still expects an app-local shared artifact
- only reintroduce a mirrored file if governance docs are updated in the same slice and the reason is explicitly documented
