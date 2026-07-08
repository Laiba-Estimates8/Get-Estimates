# Agent Prompt 02: Firestore Coverage Gaps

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

- `apps/fabricator-app/lib/features/bid_projects/**`
- `apps/fabricator-app/lib/features/notifications/**`

## Allowed Shared Files

- `apps/fabricator-app/lib/core/logging/**`
- `apps/fabricator-app/lib/core/di/modules/*.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

## Blocked Paths

- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`
- `apps/fabricator-app/lib/features/shell/**`

## Goal

Close the remaining Firestore logging gaps after the first pass, with priority on notifications parity and any bid-project edge cases that still do not emit consistent start/result/error logs.

## Required End State

- treat the existing bid-project repository instrumentation as already present
- audit owned Firestore paths for missing or inconsistent logs
- add parity logging to notifications if that surface is still behind the other repositories
- standardize denied, empty, and success event shapes where current coverage drifts
- keep business behavior unchanged

## Do Not Do

- do not redesign bid or notifications UX
- do not move ownership into shell/auth/profile lanes
- do not change root Firestore rules in this follow-up lane unless instrumentation exposes a real backend contract mismatch

## Required Verification

- `flutter analyze`
- targeted tests if added or updated

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

Update root changelog only if your slice changes shared backend contracts.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Firestore operations audited:
Remaining gaps closed:
Structured fields normalized:
Any sensitive fields redacted:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
