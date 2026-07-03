# Fabricator Agent Prompt Pack

Last updated: `2026-07-03`

This folder contains copy-paste prompts for manually assigned migration agents working on `apps/fabricator-app`.

Use these files together with:

- [FABRICATOR_MIGRATION_CHECKLIST.md](../FABRICATOR_MIGRATION_CHECKLIST.md)
- [DISPATCHER.md](./DISPATCHER.md)

## Rules

- Each agent gets exactly one prompt file.
- Agents are assumed **not** to communicate with one another.
- Owned paths are exclusive.
- Blocked paths are strict.
- Shared files may be edited only in the narrowest way needed for the lane.
- The latest code scan shows shell is cleaner than the previous checklist, while bid chat navigation, typed payload cleanup, and estimate presentation state remain active debt.

## Files

- `01-auth-completion.md`
- `02-shell-notifications-projects.md`
- `03-inspiration-gallery.md`
- `04-estimates-full-cutover.md`
- `05-bid-projects-helper-retirement.md`
- `DISPATCHER.md`

## Before Assigning

Check the checklist first and confirm no newer migration doc has replaced it.

## After An Agent Finishes

Require the agent to report back using the handoff format inside its prompt file.
