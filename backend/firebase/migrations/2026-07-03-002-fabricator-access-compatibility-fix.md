# 2026-07-03-002 Fabricator Access Compatibility Fix

## Problem

The fabricator app could authenticate successfully but still hit `PERMISSION_DENIED` on:

- open bid-project listing reads
- submitted-bid response reads
- notification listeners

The runtime app also attempted to write the shared `app_config/fabricator_categories` document from the client, which should not be required for normal fabricator startup.

## Contract Before

- `bid_projects` list access only allowed homeowner owners plus admin fallback paths
- `notifications` ownership rules only honored `targetUserId`
- older or app-written notification documents using `userId` did not satisfy the shared rule contract

## Contract After

- `bid_projects` list access allows signed-in fabricators
- `notifications` ownership rules honor both `targetUserId` and legacy `userId`
- fabricator app source is aligned to prefer `targetUserId` and no longer seeds shared config from the client

## Collections And Fields Affected

- `bid_projects`
- `bid_projects/{projectId}/responses`
- `notifications`
- `users`
- `fabricators`

Field compatibility:

- `notifications.targetUserId` is the preferred field
- `notifications.userId` remains supported for compatibility

## App Consumers Affected

- fabricator-app directly
- homeowner-app indirectly because it still carries legacy notification reads in some paths
- admin-panel and office_suite indirectly through shared backend contract consistency

## Index Changes

- none

## Rule Changes

- broadened `bid_projects` list visibility for signed-in fabricators
- broadened `notifications` ownership checks to accept both `targetUserId` and `userId`
- no storage rule changes

## Seed Or Backfill Needs

- no mandatory backfill for old notifications because compatibility support remains
- future app writes should prefer `targetUserId` and may continue carrying `userId` during transition

## Rollout Order

1. update root `firestore.rules`
2. sync app rule mirrors
3. update fabricator app query and profile fallbacks
4. update backend contract docs and changelogs
5. deploy shared Firestore rules from repo root when ready

## Verification Commands

```powershell
cd E:\Get-Estimates\apps\fabricator-app
flutter analyze
flutter test
```

Suggested runtime recheck after deploy:

- sign in as a fabricator
- verify profile loads
- verify bid feed loads
- verify submitted projects load
- verify notifications load

## Rollback Or Forward-Fix

- preferred path is forward-fix, not rollback
- if broader bid listing visibility is too wide, replace it with a server-enforced query-safe taxonomy contract in a later migration rather than silently reverting client access
