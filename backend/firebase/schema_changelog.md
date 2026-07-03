# Shared Firebase Schema Changelog

This file tracks forward-only shared backend contract changes.

## Versioning Rule

Record a new entry whenever one or more of these change:

- Firestore schema contract
- Firestore rules
- Firestore indexes
- Storage policy
- hosting-backed backend contract that changes app/backend behavior

## 2026-07-03 - Baseline Governance And Contract Documentation

- `schema_version`: `2026.07.03.1`
- `firestore_rules_version`: `2026.07.03.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What was established:

- root deploy files remain the operational Firebase authority
- `backend/firebase/` now defines the readable shared backend contract
- Firestore collections and Storage paths were documented from the current root rules
- current composite indexes were cataloged from the root indexes file
- per-app migration rule documents were added so every app knows how to change shared backend contracts safely

Related migration record:

- [2026-07-03-001-shared-firebase-governance-baseline.md](./migrations/2026-07-03-001-shared-firebase-governance-baseline.md)
