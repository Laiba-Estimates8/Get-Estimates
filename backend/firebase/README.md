# GetEstimates Shared Firebase Contract

This folder is the documentation, versioning, and migration source of truth for the shared GetEstimates Firebase backend.

## Authority Split

GetEstimates uses one interconnected Firebase backend across:

- `apps/homeowner-app`
- `apps/fabricator-app`
- `apps/admin-panel`
- `apps/office_suite`
- `apps/website`

Two layers of authority exist and must stay aligned:

1. Operational deployment authority at repo root
2. Human-readable contract, versioning, and migration authority in `backend/firebase/`

## Root Deploy Authority

These root files remain the deployable operational source of truth:

- `E:/Get-Estimates/firebase.json`
- `E:/Get-Estimates/.firebaserc`
- `E:/Get-Estimates/firestore.rules`
- `E:/Get-Estimates/firestore.indexes.json`
- `E:/Get-Estimates/storage.rules`
- `E:/Get-Estimates/storage.cors.json`

The shared Firebase Functions package now lives at:

- `E:/Get-Estimates/backend/firebase/functions`

The repo root `firebase.json` points the shared Functions deploy source at that folder.

Do not replace these with app-local authorities.

## What This Folder Owns

This folder explains and versions the backend contract behind those deploy files:

- [Firestore schema](./firestore_schema.md)
- [Storage schema](./storage_schema.md)
- [Security model](./security_model.md)
- [Index catalog](./index_catalog.md)
- [Compatibility matrix](./compatibility_matrix.md)
- [Schema changelog](./schema_changelog.md)
- [Shared migration rules](./migration_rules.md)
- [Migration records](./migrations/)
- [Per-app migration rules](./apps/)
- Shared Functions source in `./functions/`

## App Contract Summaries

- [Homeowner app](./apps/homeowner-app.md)
- [Fabricator app](./apps/fabricator-app.md)
- [Admin panel](./apps/admin-panel.md)
- [Office Suite](./apps/office_suite.md)
- [Website](./apps/website.md)

## Working Rule

When a change affects shared collections, fields, rules, indexes, storage paths, auth expectations, or hosting-backed backend behavior:

1. Read the relevant contract docs in `backend/firebase/`.
2. Update the root deploy file first.
3. Update the matching docs in `backend/firebase/` in the same slice.
4. Update the repo-wide changelog and any affected app changelogs.

## Current Baseline Version

The current documented baseline is:

- `schema_version`: `2026.07.10.1`
- `firestore_rules_version`: `2026.07.10.1`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

See [compatibility_matrix.md](./compatibility_matrix.md) for the tracked values and app guidance.
