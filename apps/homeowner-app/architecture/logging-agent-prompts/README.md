# Homeowner Logging Agent Prompt Pack

Last updated: `2026-07-08`

This folder contains the copy-paste prompts that were used to split the homeowner logger migration across four non-communicating agents.

Use these files together with:

- [HOMEOWNER_LOGGING_CHECKLIST.md](../HOMEOWNER_LOGGING_CHECKLIST.md)
- [DISPATCHER.md](./DISPATCHER.md)

## Rules

- Each agent gets exactly one prompt file.
- Agents are assumed not to communicate with one another.
- Owned paths are exclusive unless a shared file is listed explicitly.
- Shared files may be edited only in the narrowest way needed for the assigned lane.
- Each prompt is written for a non-interactive agent. It must be self-contained.

## Current Status

- All four prompt lanes have now produced code and tests in the homeowner app working tree.
- Treat these files as a dispatch archive and rerun them only for follow-up cleanup or regression work.
- Use `HOMEOWNER_LOGGING_CHECKLIST.md` as the live status source of truth.

## Files

- `01-logger-foundation-and-routing.md`
- `02-startup-auth-notifications.md`
- `03-projects-messaging-estimates-gallery.md`
- `04-state-shell-profile-trace-verification.md`
- `DISPATCHER.md`

## Before Reusing

- confirm the homeowner checklist still reflects the current logger rollout state
- remove already-finished work from any prompt before reassigning it
- assign one prompt per chat only
- do not let agents widen into fabricator or shared backend work unless the prompt explicitly calls for it

## After An Agent Finishes

Require the agent to report back using the handoff format inside its prompt file.
