# Agent Prompt 01: Logging Foundation And Routing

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

Create the shared logging foundation for the fabricator app and wire route logging into the GoRouter stack.

## Required End State

- add a reusable logger API under `lib/core/logging/`
- support `debug`, `info`, `warn`, and `error`
- add structured metadata support including `feature`, `route`, `uid`, `traceId`, and `durationMs`
- add redaction helpers for tokens, OTPs, and sensitive headers
- add route-level logging for:
  - navigation start
  - navigation complete
  - redirect
  - blocked route
  - pop
- keep visible navigation behavior unchanged

## Do Not Do

- do not instrument feature repositories directly
- do not add bid/auth/profile/messaging-specific logging logic beyond generic infrastructure
- do not refactor unrelated router behavior

## Required Verification

- `flutter analyze`
- add targeted tests only if your new infrastructure is testable in isolation

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

Update root changelog only if your slice becomes shared beyond the fabricator app.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Logger primitives added:
Route events added:
Sensitive fields redacted:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
