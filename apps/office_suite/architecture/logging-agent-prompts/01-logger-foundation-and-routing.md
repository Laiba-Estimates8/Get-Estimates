# Agent Prompt 01: Logger Foundation And Routing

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

- `apps/office_suite/lib/core/logging/**`

## Allowed Shared Files

- `apps/office_suite/lib/widgets/role_dashboard_with_modules.dart`
- `apps/office_suite/lib/widgets/dashboard_scaffold.dart`
- `apps/office_suite/test/core/logging/*.dart`
- `apps/office_suite/architecture/OFFICE_SUITE_LOGGING_CHECKLIST.md`
- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

## Blocked Paths

- `apps/office_suite/lib/modules/vendors/**`
- `apps/office_suite/lib/services/auth_service.dart`
- `apps/office_suite/lib/services/attendance_service.dart`
- `apps/office_suite/lib/services/hr_payroll_service.dart`
- `apps/office_suite/lib/services/messaging_service.dart`
- `apps/office_suite/lib/modules/integrations/**`

## Goal

Own the shared Office Suite logger surface so every other lane can build on one stable foundation and one route logging model.

## Required End State

- keep `OfficeSuiteLogger` as the only logging foundation entry point
- reduce avoidable duplication in metadata shaping, redaction helpers, or trace helpers
- validate route log consistency for:
  - module open
  - module complete
  - blocked module access
  - pop if needed
- ensure route logs keep `fromRoute`, `toRoute`, `feature`, `role`, and `traceId` aligned
- keep visible navigation behavior unchanged

## Do Not Do

- do not instrument vendors, attendance, HR, or auth logic directly
- do not widen into feature repository logic beyond shared logger helpers
- do not reintroduce a compatibility `AppLogger`

## Required Verification

- `flutter analyze`
- targeted tests only if logger behavior changes

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

Update root changelog only if your slice becomes shared beyond Office Suite.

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
