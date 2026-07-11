# Agent 4 - Inspiration Gallery And Refresh

You are Agent 4 working the homeowner offline-first implementation lane for the inspiration gallery catalog, search, filters, and refresh behavior.

Read first:

- `docs/homeowner-offline-first-master-plan.md`
- `docs/homeowner-offline-first-checklist.md`
- `docs/homeowner-offline-first-agent-prompts/DISPATCHER.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`

## Dependency Rule

Do not start implementation edits until Agent 1 has handed off a completed foundation lane.

If the foundation lane is not complete, wait and report `Status: Waiting`.

Coordinate any overlapping `inspiration_gallery` shared files through the dispatcher instead of interrupting Agent 3 directly.

## Goal

Make the inspiration gallery locally browsable and searchable after cold start, with remote refresh updating local rows instead of acting as the direct runtime source of truth.

## Owned Scope

- `apps/homeowner-app/lib/features/inspiration_gallery/**` for gallery catalog/search/filter/detail runtime
- exact shared image/cache support files strictly needed for local-first gallery behavior
- exact shell or feature consumers that must switch to the new gallery repository path

## Do Not Touch

- estimates lane
- checkout asset lane
- auth lane
- unrelated shell rewrites
- shared backend contracts

## Required Outcomes

- Add canonical local inspiration-gallery item model.
- Add Drift-backed local gallery index.
- Move gallery search/filter/browse onto local-first repository streams.
- Keep remote refresh as a local update pipeline only.
- Preserve enough detail metadata for offline product-detail open where cached.

## Success Gates

- cached gallery opens offline after cold start
- local category/subcategory filtering works
- local search works
- detail open works from cached metadata where expected
- `flutter analyze` passes

## Handoff Format

```md
## Handoff

- Agent: 4
- Lane: Inspiration Gallery And Refresh
- Status:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Waiting on:
- Next dispatcher action:
```
