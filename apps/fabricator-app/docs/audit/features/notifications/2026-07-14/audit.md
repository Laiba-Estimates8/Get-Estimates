# Fabricator Notifications Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-007
Feature Scope: `features/notifications`

## Status

Overall status: **Amber**

## Strengths

- Notifications do use a real Firestore stream filtered by `targetUserId`.
- Repository and mapper boundaries are clean and easy to understand.

## Findings

### 1. Local cache is memory-only

`NotificationsLocalDataSource` stores the last snapshot in memory, not persistent storage. After app restart, the cached state is gone.

### 2. Remote watch is the strongest part of the feature

The remote datasource is already a proper Firestore listener and gives this feature a stronger live-read story than several chat flows.

## Workflow Read

The notifications feature is not broken. It is simply underpowered on local persistence compared with the app's offline-first direction.

## Recommended Next Actions

1. Replace memory-only cache with restart-safe local persistence.
2. Keep the current Firestore stream model.
3. Revisit unread handling and notification actions in a later pass after persistence is improved.

## Evidence

- `apps/fabricator-app/lib/features/notifications/data/repositories/notifications_repository_impl.dart`
- `apps/fabricator-app/lib/features/notifications/data/datasources/notifications_remote_datasource.dart`
- `apps/fabricator-app/lib/features/notifications/data/datasources/notifications_local_datasource.dart`
