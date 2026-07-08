# Agent Prompt 04: State Coverage And End-To-End Trace Proof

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

Finish the remaining shell and state-level logging gaps and produce one real end-to-end trace proof that the logging stack works across route, UI, state, and repository layers.

## Required End State

- treat the BLoC observer and shell action logging as already present
- audit owned shell and observer paths for missing semantic UI action or state logs
- improve trace propagation only where the current shell flow still drops context
- document one real end-to-end trace through:
  - route log
  - UI action log
  - Cubit/BLoC state log
  - repository log
- leave the app with a concrete verification artifact, not just theoretical support

## Do Not Do

- do not instrument bid repository internals directly
- do not change business behavior in shell pages unless needed to pass trace context
- do not widen into homeowner or shared backend work

## Required Verification

- `flutter analyze`
- targeted tests if added or updated
- manual trace verification capture for one real shell flow

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

Update root changelog only if your slice changes shared backend contracts.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
State coverage gaps closed:
Trace propagation changes:
Manual verification flow captured:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
