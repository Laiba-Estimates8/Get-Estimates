# Agent Prompt 04: State Coverage, Shell/Profile Integration, And Trace Verification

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

- `apps/homeowner-app/lib/features/shell/**`
- `apps/homeowner-app/lib/features/profile/**`
- `apps/homeowner-app/lib/shared/presentation/bloc_observer/**`

## Allowed Shared Files

- `apps/homeowner-app/lib/core/logging/**`
- `apps/homeowner-app/lib/app/router/*.dart`
- `apps/homeowner-app/lib/app/app.dart`
- `apps/homeowner-app/test/**` only for trace and state verification
- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Blocked Paths

- `apps/homeowner-app/lib/features/auth/**`
- `apps/homeowner-app/lib/features/notifications/**`
- `apps/homeowner-app/lib/features/messaging/**`
- `apps/homeowner-app/lib/features/estimates/**`
- `apps/homeowner-app/lib/features/bid_projects/**`
- `apps/homeowner-app/lib/features/projects/**`

## Goal

Finish the remaining homeowner state-logging polish and add a follow-up verification artifact beyond the already-landed automated profile and shell trace proofs.

## Required End State

- treat the homeowner Bloc observer and the automated profile and shell trace-proof tests as already present
- audit owned shell and profile paths for missing semantic UI action or Cubit result logs
- improve trace propagation only where the current shell/profile flow still drops context
- document one follow-up verification artifact beyond the automated test:
  - ideally one real runtime trace capture
  - or one additional automated trace covering a second homeowner surface
- preserve the existing homeowner shell and profile behavior

## Do Not Do

- do not rebuild the observer or the existing profile or shell trace-proof setup from scratch
- do not rewrite shell or profile product behavior beyond what trace propagation requires
- do not instrument unrelated repository internals owned by other lanes
- do not widen into fabricator logging

## Required Verification

- `flutter analyze`
- targeted tests if added or updated
- automated or manual trace proof capture

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
State coverage gaps closed:
Shell or profile logging changes:
Follow-up trace verification added:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
