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

Finish the homeowner state-level logging coverage, connect shell and profile surfaces to the shared trace model, and produce one end-to-end trace proof.

## Required End State

- add or refine a homeowner Bloc observer that emits structured state and error logs
- ensure shell and profile surfaces emit useful UI action logs where needed
- preserve the existing homeowner shell and profile behavior
- add one automated trace-proof test that proves one shared `traceId` across:
  - route start or complete
  - UI action
  - Cubit state transition
  - repository or service event
- leave behind one concrete verification artifact, not only theoretical support

## Do Not Do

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
Trace verification added:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
