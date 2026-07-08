# Agent Prompt 03: HTTP Consolidation And Redaction Audit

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

- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`

## Allowed Shared Files

- `apps/fabricator-app/lib/core/logging/**`
- `apps/fabricator-app/lib/core/services/*.dart`
- `apps/fabricator-app/lib/core/di/modules/*.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

## Blocked Paths

- `apps/fabricator-app/lib/features/bid_projects/**`
- `apps/fabricator-app/lib/features/shell/**`

## Goal

Refine the first-pass auth/profile/support logging so repeated HTTP and repository patterns are more uniform and sensitive field redaction is fully trustworthy.

## Required End State

- treat the first-pass HTTP and repository logging as already landed
- audit owned paths for inconsistent event names, field names, or missing durations
- reduce duplicated HTTP log shaping where practical without broad architectural churn
- audit redaction coverage for tokens, OTPs, phones, and auth headers
- keep visible user behavior unchanged

## Do Not Do

- do not redesign auth/profile/support UX
- do not expand into bid-project repository internals
- do not replace the existing error monitoring backend flow unless strictly needed for follow-up logging consistency

## Required Verification

- `flutter analyze`
- update or add targeted tests if redaction or logger behavior changes

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

Update root changelog only if your slice changes shared backend contracts.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
HTTP and repo logging refined:
Redaction audit fixes applied:
Structured fields normalized:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
