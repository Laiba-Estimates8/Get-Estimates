# Agent Prompt 03: Projects, Messaging, Estimates, And Gallery

You are working in `E:\Get-Estimates` on `apps/homeowner-app`.

## Read First

- `E:\Get-Estimates\AGENTS.md`
- `E:\Get-Estimates\agent-rules-skills\MASTER_RULES.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\change-log-rules.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`
- `E:\Get-Estimates\apps\homeowner-app\architecture\HOMEOWNER_LOGGING_CHECKLIST.md`
- `E:\Get-Estimates\apps\homeowner-app\architecture\logging-agent-prompts\DISPATCHER.md`

## Repo / App Path

- Repo root: `E:\Get-Estimates`
- App root: `E:\Get-Estimates\apps\homeowner-app`

## Owned Paths

- `apps/homeowner-app/lib/features/projects/**`
- `apps/homeowner-app/lib/features/bid_projects/**`
- `apps/homeowner-app/lib/features/messaging/**`
- `apps/homeowner-app/lib/features/estimates/**`
- `apps/homeowner-app/lib/features/inspiration_gallery/**`
- `apps/homeowner-app/lib/core/images/**`

## Allowed Shared Files

- `apps/homeowner-app/lib/core/logging/**`
- `apps/homeowner-app/lib/core/utils/app_debug_log.dart`
- `apps/homeowner-app/test/**` only for narrow verification
- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Blocked Paths

- `apps/homeowner-app/lib/features/auth/**`
- `apps/homeowner-app/lib/features/notifications/**`
- `apps/homeowner-app/lib/features/profile/**`
- `apps/homeowner-app/lib/features/shell/**`
- `apps/homeowner-app/lib/app/startup/**`

## Goal

Close the remaining structured-logging consistency gaps in homeowner projects, bids, messaging, estimates, gallery, and image-loading surfaces after the first rollout landed.

## Required End State

- treat the main structured logger coverage for these surfaces as already present
- audit owned paths for remaining legacy-style `appDebugLog(...)` calls that should become explicit structured events
- normalize event-family naming where one owned path still differs from the shared homeowner logger patterns
- keep existing user-facing project, messaging, estimate, and gallery behavior unchanged

## Do Not Do

- do not rebuild these feature logs from scratch
- do not rewrite homeowner repository architecture beyond what logging requires
- do not change shared backend contracts
- do not widen into startup or auth flows

## Required Verification

- `flutter analyze`
- targeted tests if added or updated

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Projects and bids logging changes:
Messaging logging changes:
Estimate and gallery logging changes:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
