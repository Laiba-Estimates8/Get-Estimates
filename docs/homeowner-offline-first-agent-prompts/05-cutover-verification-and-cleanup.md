# Agent 5 - Cutover, Verification, And Cleanup

You are Agent 5 working the homeowner offline-first implementation lane for cutover, cleanup, verification, and checklist reconciliation.

Read first:

- `docs/homeowner-offline-first-master-plan.md`
- `docs/homeowner-offline-first-checklist.md`
- `docs/homeowner-offline-first-agent-prompts/DISPATCHER.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`

## Dependency Rule

Do not start implementation edits until Agents 1 through 4 have produced handoffs for their lanes.

If upstream lanes are incomplete, wait and report `Status: Waiting`.

## Goal

Finish the runtime cutover where the earlier lanes are complete, remove remaining duplicate runtime truths, verify behavior, and reconcile the checklist plus changelogs to the actual worktree state.

## Owned Scope

- final cutover files spanning the completed lanes
- cleanup of temporary adapters that are no longer needed
- final verification additions
- tests and documentation updates
- checklist and changelog truth-sync

## Do Not Touch

- invent foundational schema or sync abstractions that belong to Agent 1
- re-architect incomplete feature lanes instead of recording blockers
- shared backend contracts unless a verified shared-contract change is explicitly necessary

## Required Outcomes

- Complete runtime cutover for any fully migrated feature lanes.
- Remove direct runtime dependence on legacy in-memory or Firestore-driven source-of-truth paths where replacement is complete.
- Run verification and update the checklist to match the real current state.
- Record blockers clearly for any lane that is not fully finished instead of pretending completion.

## Success Gates

- `flutter analyze` passes
- targeted tests for completed offline-first lanes pass
- checklist reflects the true phase status
- no completed lane still depends on an older runtime source of truth

## Handoff Format

```md
## Handoff

- Agent: 5
- Lane: Cutover, Verification, And Cleanup
- Status:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Waiting on:
- Next dispatcher action:
```
