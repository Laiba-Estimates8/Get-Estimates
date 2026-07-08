# Fabricator Logging Follow-Up Agent Prompt Pack

Last updated: `2026-07-08`

This folder contains the copy-paste prompts that were used to split the remaining fabricator logging work across four non-communicating agents after the initial rollout landed.

Use these files together with:

- [FABRICATOR_LOGGING_CHECKLIST.md](../FABRICATOR_LOGGING_CHECKLIST.md)
- [DISPATCHER.md](./DISPATCHER.md)

## Rules

- Each agent gets exactly one prompt file.
- Agents are assumed not to communicate with one another.
- Owned paths are exclusive unless a shared file is listed explicitly.
- Shared files may be edited only in the narrowest way needed for the assigned lane.
- Each prompt is written for a non-interactive agent. It must be self-contained.

## Current Status

- All four prompt lanes have now been completed and reconciled against the codebase.
- Treat these files as a dispatch archive and rerun them only for regressions or a second logging pass.
- Use `FABRICATOR_LOGGING_CHECKLIST.md` as the live status source of truth.

## Files

- `01-logging-foundation-and-routing.md`
- `02-firestore-bids-and-projects.md`
- `03-http-auth-profile-support.md`
- `04-state-shell-trace-verification.md`
- `DISPATCHER.md`

## Before Reusing

- confirm the checklist still points to the current logger architecture
- remove already-finished items from any prompt before reassigning it
- assign one prompt per chat only
- treat these prompts as follow-up work only, not fresh implementation prompts

## After An Agent Finishes

Require the agent to report back using the handoff format inside its prompt file.
