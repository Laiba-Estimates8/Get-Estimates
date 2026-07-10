# Agent Prompt 03: HTTP, Auth, And Redaction Audit

You are working in `E:\Get-Estimates` on `apps/office_suite`.

## Read First

- `E:\Get-Estimates\AGENTS.md`
- `E:\Get-Estimates\agent-rules-skills\MASTER_RULES.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\change-log-rules.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`
- `E:\Get-Estimates\apps\office_suite\architecture\OFFICE_SUITE_LOGGING_CHECKLIST.md`
- `E:\Get-Estimates\apps\office_suite\architecture\logging-agent-prompts\DISPATCHER.md`

## Repo / App Path

- Repo root: `E:\Get-Estimates`
- App root: `E:\Get-Estimates\apps\office_suite`

## Owned Paths

- `apps/office_suite/lib/main.dart`
- `apps/office_suite/lib/services/auth_service.dart`
- `apps/office_suite/lib/modules/integrations/**`
- `apps/office_suite/lib/services/notification_sound.dart`
- `apps/office_suite/lib/services/vetting_pricing_service.dart`

## Allowed Shared Files

- `apps/office_suite/lib/core/logging/**`
- `apps/office_suite/test/core/logging/*.dart`
- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

## Blocked Paths

- `apps/office_suite/lib/modules/vendors/**`
- `apps/office_suite/lib/services/attendance_service.dart`
- `apps/office_suite/lib/services/hr_payroll_service.dart`
- `apps/office_suite/lib/services/messaging_service.dart`
- `apps/office_suite/lib/modules/hr_reach/**`

## Goal

Refine Office Suite bootstrap/auth and HTTP probe logging so sensitive values are redacted and repeated request patterns are consistent.

## Required End State

- audit auth/bootstrap logs for consistent event shape and redaction
- audit API connection probe logs for header/token leakage
- reduce avoidable duplication in HTTP request/response log shaping where practical
- replace any remaining owned ad-hoc debug output with structured logger calls
- keep visible user behavior unchanged

## Do Not Do

- do not redesign the login flow
- do not expand into vendors or messaging logic
- do not modify backend contracts or Hosting configuration in this lane

## Required Verification

- `flutter analyze`
- targeted tests if redaction or logger behavior changes

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

Update root changelog only if your slice changes shared backend contracts.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
HTTP and auth logging refined:
Redaction audit fixes applied:
Structured fields normalized:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
