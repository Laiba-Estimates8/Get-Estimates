# Homeowner Migration Coordination Guide

This file exists so multiple chats can work on the homeowner architecture migration without colliding.

Read this file before making any homeowner migration change.

## Primary Inputs

- Master plan: [homeowner-clean-architecture-migration-plan.md](./homeowner-clean-architecture-migration-plan.md)
- Target standard: [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md)
- Repo Flutter rules: [flutter-architecture-rules.md](../../../../agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md)

## Coordination Rules

- Each chat must claim one workstream only.
- Each chat must edit only the files inside its assigned scope unless the master plan explicitly allows a shared touchpoint.
- If a chat needs a cross-workstream change, it must record the dependency in this file instead of making an unplanned grab across another lane.
- No chat may move Firebase schema, Firestore rules, Firestore indexes, Storage rules, or shared backend contracts unless that work is explicitly approved and coordinated at repo root.
- No chat may add new legacy code under `lib/data/`, `lib/presentation/`, or `lib/screens/`.

## Shared Touchpoints

These files are high-collision areas and should be edited by only one chat at a time:

- `apps/homeowner-app/lib/main.dart`
- `apps/homeowner-app/lib/app/app.dart`
- `apps/homeowner-app/lib/app/router/app_router.dart`
- `apps/homeowner-app/lib/app/app_navigator.dart`
- `apps/homeowner-app/lib/core/storage/local_storage_service.dart`
- `apps/homeowner-app/pubspec.yaml`

If a workstream needs one of these files, claim it in the tracker first.

## Workstream Boundaries

### Lane A - Auth

- Allowed:
  - `apps/homeowner-app/lib/features/auth/**`
  - temporary auth adapters in `apps/homeowner-app/lib/app/**`
- Avoid:
  - estimate pages
  - bid project files
  - generic shared widget extraction unless auth-specific

### Lane B - Shared UI Extraction

- Allowed:
  - `apps/homeowner-app/lib/shared/**`
  - reusable widget moves from `apps/homeowner-app/lib/presentation/widgets/**`
- Avoid:
  - feature business logic
  - routing changes
  - auth workflow logic

### Lane C - Shell, Navigation, And App Surface

- Allowed:
  - `apps/homeowner-app/lib/app/**`
  - `apps/homeowner-app/lib/features/shell/**`
  - shell-specific widgets currently under `lib/presentation/widgets`
- Avoid:
  - auth internals
  - estimate business rules
  - backend service changes

### Lane D - Bid Projects, Messaging, Notifications, Profile

- Allowed:
  - `apps/homeowner-app/lib/features/bid_projects/**`
  - new `features/messaging/**`
  - new `features/notifications/**`
  - new `features/profile/**`
- Avoid:
  - estimate calculators
  - auth files unless using stable contracts only

### Lane E - Estimates, Checkout, Projects, Space Designer, Inspiration

- Allowed:
  - `apps/homeowner-app/lib/features/estimates/**`
  - new `features/checkout/**`
  - new `features/projects/**`
  - new `features/space_designer/**`
  - new `features/inspiration_gallery/**`
  - new `features/ai_chat/**`
- Avoid:
  - auth files
  - app router ownership unless coordinated with Lane C

## Change Tracker Template

Copy this section when a chat starts work:

```md
## Active Claim

- Chat:
- Lane:
- Scope:
- Shared touchpoints claimed:
- Planned files:
- Blockers:
- Status:
```

## Handoff Template

Use this when a chat finishes:

```md
## Handoff

- Chat:
- Lane:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Follow-up for next chat:
```

## Merge Safety Rules

- Move files in small batches.
- Prefer compatibility wrappers during cutover.
- Run `dart analyze` on the touched homeowner scope before handoff.
- Update `changelogs/homeowner/YYYY-MM-DD.md` at the end of each lane session.
- Update `changelogs/YYYY-MM-DD.md` too when the change is architectural, shared, or multi-lane.

## Recommended Execution Order

1. Lane A - Auth stabilization
2. Lane B - Shared UI extraction baseline
3. Lane C - Shell and router alignment
4. Lane D - Bid projects plus communication features
5. Lane E - Estimates and remaining homeowner domain slices

## Stop Conditions

Stop and realign before continuing if:

- two chats need the same shared touchpoint file
- a migration requires Firebase contract changes
- a feature boundary is unclear
- a chat is about to create new logic in legacy folders
