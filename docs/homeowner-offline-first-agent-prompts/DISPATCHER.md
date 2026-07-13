# Homeowner Offline-First Dispatcher

Last updated: `2026-07-11`
App: `apps/homeowner-app`

Use this dispatcher to coordinate five non-interruptive agent threads implementing the homeowner offline-first plan.

The agents do not talk to each other directly.
They report through dispatcher-style handoffs only.
If a dependency lane is not complete, the blocked lane must wait instead of freelancing into another scope.

## Source Of Truth

- Master plan: [../homeowner-offline-first-master-plan.md](../homeowner-offline-first-master-plan.md)
- Live checklist: [../homeowner-offline-first-checklist.md](../homeowner-offline-first-checklist.md)
- Repo architecture standard: [../../agent-rules-skills/architecture/ARCHITECTURE.md](../../agent-rules-skills/architecture/ARCHITECTURE.md)

## Shared Touchpoints

These are high-collision files and may be edited only when strictly required by lane scope:

- `apps/homeowner-app/pubspec.yaml`
- `apps/homeowner-app/lib/main.dart`
- `apps/homeowner-app/lib/bootstrap.dart`
- `apps/homeowner-app/lib/app/**`
- `apps/homeowner-app/lib/core/persistence/**`
- `apps/homeowner-app/lib/core/sync/**`
- `apps/homeowner-app/lib/features/estimates/shared/**`
- `apps/homeowner-app/lib/features/inspiration_gallery/**`
- `apps/homeowner-app/lib/features/checkout/**`
- `apps/homeowner-app/lib/features/shell/**`
- `docs/homeowner-offline-first-checklist.md`
- `changelogs/homeowner/2026-07-11.md`
- `changelogs/2026-07-11.md`

## Lane Table

| Agent | Lane | Owned Paths | Blocked/Do Not Touch | Dependency | Current Status | Expected Output |
|---|---|---|---|---|---|---|
| 1 | Foundation + Sync Core | `apps/homeowner-app/pubspec.yaml`, `lib/core/persistence/**`, `lib/core/sync/**`, app bootstrap/DI for new local database services | feature cutover logic beyond the narrowest bootstrap wiring | none | ready | Drift/Hive deps, database shell, sync core shell, owner-scope foundations |
| 2 | Saved Estimates + Drafts | `lib/features/estimates/**`, estimate-related app wiring, exact supporting shared models | designs, assets, gallery internals except strict shared foundations from Lane 1 | wait for Lane 1 foundation to land | waiting | local-first estimates and draft layer with sync queue integration |
| 3 | Saved Designs + Assets | `lib/features/inspiration_gallery/data/stores|repositories|datasources/**` for wishlist lane, `lib/features/checkout/**` asset lane, exact saved-tabs consumers | estimate internals, gallery catalog lane except minimal shared models | wait for Lane 1 foundation; may overlap with Lane 4 only through dispatcher-approved shared files | waiting | local-first saved designs and purchased assets |
| 4 | Inspiration Gallery Catalog + Refresh | `lib/features/inspiration_gallery/**` catalog/search/filter/detail runtime, exact shared image/cache support | estimates lane, assets lane, auth lane, unrelated shell rewrites | wait for Lane 1 foundation; coordinate shared gallery files with Lane 3 through dispatcher only | waiting | local gallery index, local-first browse/search/filter/refresh |
| 5 | Cutover + Verification + Cleanup | final runtime cutover, cleanup, verification docs/tests/changelogs/checklist | foundational schema invention, first-pass feature modeling already owned by other lanes | waits for Lanes 1-4 handoffs | waiting | cutover, cleanup, tests, checklist updates, final verification evidence |

## Required Execution Order

1. Lane 1 starts first.
2. Lane 2 waits until Lane 1 foundation handoff is complete.
3. Lane 3 waits until Lane 1 foundation handoff is complete.
4. Lane 4 waits until Lane 1 foundation handoff is complete.
5. Lane 3 and Lane 4 may run in parallel only if they do not take the same shared gallery files at the same time.
6. Lane 5 waits for Lanes 2, 3, and 4 completion handoffs.

## Waiting Rules

- If your dependency lane is incomplete, set status to `Waiting`.
- While waiting, do not edit another lane's scope.
- While waiting, you may:
  - review the source-of-truth docs
  - inspect owned files
  - prepare a narrow implementation plan in your lane notes
- Do not perform cutover work while marked `Waiting`.

## Start Template

```md
## Active Claim

- Agent:
- Lane:
- Scope:
- Shared touchpoints claimed:
- Planned files:
- Dependency status:
- Blockers:
- Status: In progress
```

## Handoff Template

```md
## Handoff

- Agent:
- Lane:
- Status:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Waiting on:
- Next dispatcher action:
```

## Done Criteria By Lane

### Lane 1

- Drift and Hive dependencies added
- app database shell added
- sync core shell added
- owner-scope foundation defined
- bootstrap wiring safe and analyzable

### Lane 2

- estimates list and draft persistence moved onto local-first foundations
- queue writes are transactional with local estimate mutations
- guest and signed-in estimates converge on one local runtime model

### Lane 3

- saved designs and purchased assets no longer rely on Firestore-backed in-memory state as runtime truth
- local-first repository path exists for both

### Lane 4

- gallery catalog is persisted locally
- local-first search/filter/browse works
- remote refresh updates local rows instead of blanking the UI

### Lane 5

- direct runtime dependence on old source-of-truth stores/listeners is cleaned up where the cutover is complete
- checklist updated with the real state
- verification evidence recorded

## Dispatcher Note

This dispatcher is meant for non-interruptive execution. Agents should wait for handoffs, not for conversational approval.
