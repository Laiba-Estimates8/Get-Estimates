# Agent Prompt 04: State Shell And Trace Verification

You are working in `E:\Get-Estimates` on `apps/fabricator-app`.

## Read First

- `E:\Get-Estimates\AGENTS.md`
- `E:\Get-Estimates\agent-rules-skills\MASTER_RULES.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\change-log-rules.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`
- `E:\Get-Estimates\apps\fabricator-app\architecture\FABRICATOR_LOGGING_CHECKLIST.md`
- `E:\Get-Estimates\apps\fabricator-app\architecture\logging-agent-prompts\DISPATCHER.md`

## Repo / App Path

- Repo root: `E:\Get-Estimates`
- App root: `E:\Get-Estimates\apps\fabricator-app`

## Owned Paths

- `apps/fabricator-app/lib/features/shell/**`
- `apps/fabricator-app/lib/shared/presentation/bloc_observer/**`

## Allowed Shared Files

- `apps/fabricator-app/lib/core/logging/**`
- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/lib/core/di/modules/*.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

## Blocked Paths

- `apps/fabricator-app/lib/features/bid_projects/**`
- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`

## Goal

Add structured state-transition logging and verify that route, UI, and request traces can be followed through shell-driven fabricator flows.

## Required End State

- extend the Fabricator BLoC observer to emit structured state and error logs
- add shell-level UI action logging for key navigation actions if needed in owned paths
- ensure shell projects and shell bid entry surfaces preserve `traceId` context where practical
- verify at least one end-to-end flow can be traced through:
  - route log
  - Cubit/BLoC state log
  - repository log

## Do Not Do

- do not instrument bid repository internals directly
- do not change business behavior in shell pages unless needed to pass trace context
- do not widen into homeowner or shared backend work

## Required Verification

- `flutter analyze`
- targeted tests if added or updated
- manual trace verification plan for one shell flow

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

Update root changelog only if your slice changes shared backend contracts.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
State owners instrumented:
Trace propagation changes:
Manual verification flow traced:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
