# Homeowner Logging Agent Prompt Pack

Last updated: `2026-07-08`

This folder contains copy-paste prompts for four non-communicating agents working on the homeowner logger migration.

Use these files together with:

- [HOMEOWNER_LOGGING_CHECKLIST.md](../HOMEOWNER_LOGGING_CHECKLIST.md)
- [DISPATCHER.md](./DISPATCHER.md)

## Rules

- Each agent gets exactly one prompt file.
- Agents are assumed not to communicate with one another.
- Owned paths are exclusive unless a shared file is listed explicitly.
- Shared files may be edited only in the narrowest way needed for the assigned lane.
- Each prompt is written for a non-interactive agent. It must be self-contained.

## Files

- `01-logger-foundation-and-routing.md`
- `02-startup-auth-notifications.md`
- `03-projects-messaging-estimates-gallery.md`
- `04-state-shell-profile-trace-verification.md`
- `DISPATCHER.md`

## Before Assigning

- confirm the homeowner checklist is still the current rollout plan
- assign one prompt per chat only
- do not let agents widen into fabricator or shared backend work unless the prompt explicitly calls for it

## After An Agent Finishes

Require the agent to report back using the handoff format inside its prompt file.
