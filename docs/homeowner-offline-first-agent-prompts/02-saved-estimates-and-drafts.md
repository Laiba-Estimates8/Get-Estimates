# Agent 2 - Saved Estimates And Drafts

You are Agent 2 working the homeowner offline-first implementation lane for saved estimates and estimate drafts.

Read first:

- `docs/homeowner-offline-first-master-plan.md`
- `docs/homeowner-offline-first-checklist.md`
- `docs/homeowner-offline-first-agent-prompts/DISPATCHER.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`

## Dependency Rule

Do not start implementation edits until Agent 1 has handed off a completed foundation lane.

If the foundation lane is not complete, wait and report `Status: Waiting`.

## Goal

Make My Estimates and estimate drafts local first with Drift-backed persistence and sync-queue integration.

## Owned Scope

- `apps/homeowner-app/lib/features/estimates/**`
- estimate-specific app wiring or feature accessors needed for local-first cutover
- exact shared local models or mappers required only for estimates
- saved-estimates consumers that must switch from remote-first or in-memory-only behavior to repository-driven local streams

## Do Not Touch

- saved designs lane
- purchased assets lane
- gallery catalog lane except the smallest estimate-owned cross-feature payload type if unavoidable
- shared backend contracts

## Required Outcomes

- Add canonical local saved-estimate and estimate-draft models.
- Add local datasource and repository paths for estimates.
- Persist guest and signed-in estimates through one local-first model.
- Persist drafts for supported homeowner estimate flows.
- Save local mutations transactionally with sync tasks.
- Remove runtime dependence on raw Firestore streams for the estimates surface where this lane fully cuts over.

## Success Gates

- guest estimates survive app restart
- signed-in estimates survive app restart
- drafts survive app restart
- offline create/update/delete estimate reconciles after reconnect
- `flutter analyze` passes

## Handoff Format

```md
## Handoff

- Agent: 2
- Lane: Saved Estimates And Drafts
- Status:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Waiting on:
- Next dispatcher action:
```
