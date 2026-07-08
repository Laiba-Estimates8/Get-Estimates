# Agent Prompt 02: Firestore Bids And Projects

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

Instrument the fabricator bid and project data flows with structured Firestore logging.

## Required End State

- log Firestore query start, success, empty, and failure for:
  - open bid listings
  - submitted bids
  - project context load
  - bid submission
  - bid chat streams if touched in owned paths
- log query shape details including:
  - collection or document path
  - filters
  - orderBy
  - limit
  - route if available
  - uid
  - city
  - traceId
- include duration where practical
- keep business behavior unchanged

## Do Not Do

- do not redesign bid UX
- do not move ownership into shell/auth/profile lanes
- do not change root Firestore rules in this planning lane unless absolutely required and directly caused by your instrumentation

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
Firestore operations instrumented:
Structured fields logged:
Any sensitive fields redacted:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
