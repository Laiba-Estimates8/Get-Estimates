# Homeowner Offline-First Agent Prompt Pack

Last updated: `2026-07-11`

This folder contains a dispatcher plus five self-contained prompts for implementing the homeowner offline-first master plan in non-overlapping lanes.

Use these files together with:

- [../homeowner-offline-first-master-plan.md](../homeowner-offline-first-master-plan.md)
- [../homeowner-offline-first-checklist.md](../homeowner-offline-first-checklist.md)
- [DISPATCHER.md](./DISPATCHER.md)

## Operating Model

- Each agent gets exactly one prompt file.
- Agent threads do not interrupt one another directly.
- Agents communicate only through dispatcher-style handoff updates.
- If a dependency lane is not finished, the dependent lane waits and reports `waiting`.
- Shared files may be edited only when the dispatcher explicitly allows them.

## Files

- `DISPATCHER.md`
- `01-foundation-and-sync-core.md`
- `02-saved-estimates-and-drafts.md`
- `03-saved-designs-and-assets.md`
- `04-inspiration-gallery-and-refresh.md`
- `05-cutover-verification-and-cleanup.md`

## Before Dispatching

- confirm the checklist still reflects the current repo state
- assign one prompt per thread only
- do not let an agent widen into another lane because a dependency is slow
- require each agent to report back using the handoff format in its prompt

## After An Agent Finishes

Require the agent to report back with:

- what completed
- what remains
- exact files changed
- verification run
- whether the lane is complete or waiting on another lane
