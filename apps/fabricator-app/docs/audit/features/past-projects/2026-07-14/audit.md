# Fabricator Past Projects Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-006
Feature Scope: `features/past_projects`

## Status

Overall status: **Amber**

## Strengths

- Past projects now use a real Firestore and Storage contract.
- Save, load, and reorder behavior are implemented against `fabricators/{uid}/past_projects`.
- Multi-image handling and profile publication intent are represented in the repository contract.

## Findings

### 1. Offline-first depth is still limited

This feature does not yet have a local datasource or an explicit queued-write strategy.

### 2. The backend contract is now real

This is no longer just a session-seeded placeholder flow. That is a major maturity step and makes future hardening worthwhile.

### 3. Result semantics are thinner than stronger slices

Compared with profile and messaging, this feature still uses simpler remote-first methods and less expressive result handling.

## Workflow Read

Past projects are functionally real and worth building on. The next gains should be offline-first consistency and write-state feedback rather than structural rewrite.

## Recommended Next Actions

1. Add a local datasource and cache layer.
2. Define queued-save behavior for weak-network sessions.
3. Revisit save/reorder result reporting once the feature is tested more broadly on device.

## Evidence

- `apps/fabricator-app/lib/features/past_projects/data/repositories/firestore_fabricator_past_projects_repository.dart`
- `apps/fabricator-app/lib/features/past_projects/presentation/cubit/fabricator_past_projects_cubit.dart`
