# Agent 3 - Saved Designs And Assets

You are Agent 3 working the homeowner offline-first implementation lane for My Designs and My Assets.

Read first:

- `docs/homeowner-offline-first-master-plan.md`
- `docs/homeowner-offline-first-checklist.md`
- `docs/homeowner-offline-first-agent-prompts/DISPATCHER.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`

## Dependency Rule

Do not start implementation edits until Agent 1 has handed off a completed foundation lane.

If the foundation lane is not complete, wait and report `Status: Waiting`.

## Goal

Move saved designs and purchased assets onto local-first runtime truth backed by Drift, with remote sync or refresh feeding local storage instead of driving the UI directly.

## Owned Scope

- saved-design local/repository/datasource work under `inspiration_gallery`
- purchased-assets local/repository/datasource work under `checkout`
- exact saved-tabs consumers that must switch to local-first repository state
- exact detail-page ownership consumers that must stop depending on remote-backed in-memory runtime truth

## Do Not Touch

- estimates lane
- gallery catalog/search/filter lane except narrow shared saved-design metadata touchpoints coordinated through the dispatcher
- shared backend contracts

## Required Outcomes

- Add canonical local saved-design model and purchased-asset model.
- Add Drift-backed local datasources and repository paths.
- Make wishlist heart/unheart local-first.
- Make My Assets local-first for browsing and ownership checks.
- Reduce or retire runtime dependence on `savedDesignStrings` and `purchasedAssetStrings` as live UI truth.

## Success Gates

- saved designs survive restart
- offline heart/unheart works and later reconciles
- purchased assets survive restart
- ownership checks work offline after prior sync
- `flutter analyze` passes

## Handoff Format

```md
## Handoff

- Agent: 3
- Lane: Saved Designs And Assets
- Status:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Waiting on:
- Next dispatcher action:
```
