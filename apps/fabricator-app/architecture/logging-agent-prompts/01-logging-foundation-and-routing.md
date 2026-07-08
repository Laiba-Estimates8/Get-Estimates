# Agent Prompt 01: Logger Cleanup And Route Validation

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

- `apps/fabricator-app/lib/core/logging/**`

## Allowed Shared Files

- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/lib/core/di/modules/*.dart`
- `apps/fabricator-app/lib/core/services/*.dart`
- `apps/fabricator-app/test/app/di/injection_test.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

## Blocked Paths

- `apps/fabricator-app/lib/features/bid_projects/**`
- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`
- `apps/fabricator-app/lib/features/shell/**`

## Goal

Refine the already-landed logging foundation and route logging so the core logger surface is cleaner, more consistent, and easier for the remaining lanes to reuse.

## Required End State

- treat the existing `lib/core/logging/` foundation as already present
- review and reduce avoidable duplication in logger helper APIs or metadata shaping
- validate route log consistency for:
  - navigation start
  - navigation complete
  - redirect
  - blocked route
  - pop
- ensure route logs always keep path, route name, feature, and trace id aligned
- tighten redaction behavior only where gaps are found
- keep visible navigation behavior unchanged

## Do Not Do

- do not rebuild the logger foundation from scratch
- do not instrument feature repositories directly
- do not add bid/auth/profile/messaging-specific logging logic beyond generic infrastructure
- do not refactor unrelated router behavior

## Required Verification

- `flutter analyze`
- add or update targeted logging tests only if your refinements change logger behavior

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

Update root changelog only if your slice becomes shared beyond the fabricator app.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Logger primitives refined:
Route logging fixes made:
Redaction fixes made:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
