# Agent Prompt 04: Attendance, HR, Messaging, And Trace Proof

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

- `apps/office_suite/lib/services/attendance_service.dart`
- `apps/office_suite/lib/services/hr_payroll_service.dart`
- `apps/office_suite/lib/services/messaging_service.dart`
- `apps/office_suite/lib/modules/attendance/**`
- `apps/office_suite/lib/modules/hr_reach/**`
- `apps/office_suite/lib/modules/messaging/**`
- `apps/office_suite/lib/modules/payslip/**`

## Allowed Shared Files

- `apps/office_suite/lib/core/logging/**`
- `apps/office_suite/lib/widgets/dashboard_scaffold.dart`
- `apps/office_suite/test/core/logging/*.dart`
- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

## Blocked Paths

- `apps/office_suite/lib/main.dart`
- `apps/office_suite/lib/services/auth_service.dart`
- `apps/office_suite/lib/modules/vendors/**`
- `apps/office_suite/lib/modules/integrations/**`

## Goal

Strengthen structured logging for attendance, HR, and messaging flows and leave behind one concrete end-to-end trace proof for Office Suite.

## Required End State

- audit owned service and screen paths for missing semantic stream, UI action, or error logs
- improve trace propagation only where attendance, HR, or messaging flows still drop context
- ensure owned debug output is fully removed
- document one real end-to-end Office Suite flow that can be followed through:
  - route log
  - UI action log
  - service or Firestore log
  - final success or error log
- keep visible business behavior unchanged

## Do Not Do

- do not instrument auth or vendors internals directly
- do not change backend rules in this lane
- do not widen into other apps

## Required Verification

- `flutter analyze`
- targeted tests if added
- manual trace verification capture for one real Office Suite flow

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

Update root changelog only if your slice changes shared backend contracts.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
State or service coverage gaps closed:
Trace propagation changes:
Manual verification flow captured:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
