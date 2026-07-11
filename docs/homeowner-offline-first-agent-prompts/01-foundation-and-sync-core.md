# Agent 1 - Foundation And Sync Core

You are Agent 1 working the homeowner offline-first implementation lane for foundation and sync core.

Read first:

- `docs/homeowner-offline-first-master-plan.md`
- `docs/homeowner-offline-first-checklist.md`
- `docs/homeowner-offline-first-agent-prompts/DISPATCHER.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`
- `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`

## Goal

Lay the technical foundation for the homeowner offline-first migration without cutting over feature behavior yet.

## Owned Scope

- `apps/homeowner-app/pubspec.yaml`
- `apps/homeowner-app/lib/core/persistence/**`
- `apps/homeowner-app/lib/core/sync/**`
- minimal bootstrap or app wiring needed to initialize new persistence services
- exact shared value types or app DI files required for the foundation
- checklist/changelog touchpoints only as needed

## Do Not Touch

- feature cutover logic for estimates, designs, assets, or gallery beyond the smallest wiring required
- shared Firebase rules, indexes, or backend contracts
- broad shell or router rewrites

## Required Outcomes

- Add Drift and Hive dependencies plus required codegen tooling.
- Add `app_database.dart` and the first migration shell.
- Add sync-core scaffolding for queue, scheduler, handler dispatch, retry/backoff, and task models.
- Define owner-scope foundation for signed-in and guest local data.
- Wire the database bootstrap so later feature lanes can use it.

## Success Gates

- `flutter analyze` passes in `apps/homeowner-app`
- new foundation compiles cleanly
- later lanes can depend on the new database and sync abstractions without inventing their own foundations

## Handoff Format

Report back exactly like this:

```md
## Handoff

- Agent: 1
- Lane: Foundation And Sync Core
- Status:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Waiting on:
- Next dispatcher action:
```
