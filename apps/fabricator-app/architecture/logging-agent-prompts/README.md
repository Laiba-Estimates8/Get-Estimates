# Fabricator Logging Follow-Up Agent Prompt Pack

Last updated: `2026-07-08`

This folder contains copy-paste prompts for four non-communicating agents working on the remaining fabricator logging gaps after the initial rollout landed.

Use these files together with:

- [FABRICATOR_LOGGING_CHECKLIST.md](../FABRICATOR_LOGGING_CHECKLIST.md)
- [DISPATCHER.md](./DISPATCHER.md)

## Rules

- Each agent gets exactly one prompt file.
- Agents are assumed not to communicate with one another.
- Owned paths are exclusive unless a shared file is listed explicitly.
- Shared files may be edited only in the narrowest way needed for the assigned lane.
- Each prompt is written for a non-interactive agent. It must be self-contained.

## Files

- `01-logging-foundation-and-routing.md`
- `02-firestore-bids-and-projects.md`
- `03-http-auth-profile-support.md`
- `04-state-shell-trace-verification.md`
- `DISPATCHER.md`

## Before Assigning

- confirm the initial logger foundation is already present in `lib/core/logging/`
- confirm the checklist has not been replaced by a newer logging plan
- assign one prompt per chat only
- treat these prompts as follow-up work only, not fresh implementation prompts

## After An Agent Finishes

Require the agent to report back using the handoff format inside its prompt file.
