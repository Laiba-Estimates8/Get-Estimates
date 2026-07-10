# Agent Prompt 02: Firestore Coverage And Vendors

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

- `apps/office_suite/lib/modules/vendors/**`
- `apps/office_suite/lib/screens/super_admin_dashboard.dart`

## Allowed Shared Files

- `apps/office_suite/lib/widgets/role_dashboard_with_modules.dart`
- `apps/office_suite/lib/widgets/dashboard_scaffold.dart`
- `apps/office_suite/lib/core/logging/**`
- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

## Blocked Paths

- `apps/office_suite/lib/services/auth_service.dart`
- `apps/office_suite/lib/services/attendance_service.dart`
- `apps/office_suite/lib/services/hr_payroll_service.dart`
- `apps/office_suite/lib/services/messaging_service.dart`
- `apps/office_suite/lib/modules/integrations/**`

## Goal

Close the Firestore and dashboard logging gaps around vendors, verification documents, and executive KPI streams.

## Required End State

- audit owned Firestore reads, writes, and streams for missing or inconsistent logs
- ensure vendor document upload and preview flows emit structured logs without leaking sensitive document identifiers
- standardize dashboard KPI error logging for denied, empty, and success states where practical
- keep user behavior unchanged

## Do Not Do

- do not redesign the vendor UI
- do not widen into auth, HR, or messaging internals
- do not change shared backend rules unless a real contract mismatch is discovered

## Required Verification

- `flutter analyze`
- targeted tests if added

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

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
