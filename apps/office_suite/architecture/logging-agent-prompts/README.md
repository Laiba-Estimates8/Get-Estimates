# Office Suite Logging Agent Prompt Pack

Last updated: `2026-07-08`

This folder contains copy-paste prompts for splitting the Office Suite logging migration across four non-communicating agents.

Use these files together with:

- [OFFICE_SUITE_LOGGING_CHECKLIST.md](../OFFICE_SUITE_LOGGING_CHECKLIST.md)
- [DISPATCHER.md](./DISPATCHER.md)

## Current Status

The prompt pack itself is complete.

The Office Suite logger migration is no longer at the blank-slate stage:

- the shared logger foundation exists
- the main migration lanes have already been implemented
- the current big-bang migration scope is complete
- any remaining work is follow-up QA capture or future observability polish

Use these prompts now only for follow-up refinements or new Office Suite logging surfaces, not as if the migration has not started yet.

## Rules

- Each agent gets exactly one prompt file.
- Agents are assumed not to communicate with one another.
- Owned paths are exclusive unless a shared file is listed explicitly.
- Shared files may be edited only in the narrowest way needed for the assigned lane.
- Each prompt is written for a non-interactive agent and should be pasted as-is.

## Files

- `01-logger-foundation-and-routing.md`
- `02-firestore-and-vendors.md`
- `03-http-auth-and-redaction.md`
- `04-state-hr-messaging-and-trace-proof.md`
- `DISPATCHER.md`

## Before Reusing

- confirm the checklist still matches the current Office Suite logger architecture
- remove already-finished tasks from any prompt before reassigning it
- assign one prompt per chat only
- treat these prompts as lane prompts, not as fresh product requirement docs

## After An Agent Finishes

Require the agent to report back using the handoff format inside its prompt file.
