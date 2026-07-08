# Office Suite Logging Migration Dispatcher

Last updated: `2026-07-08`
App: `apps/office_suite`

Use this sheet to assign four non-communicating agents without rewriting context.
This dispatcher assumes the big-bang structured logger direction is already approved.

## Status Note

This dispatcher is now best used for completion and cleanup work.

Current repo state indicates:

- prompt-pack setup is complete
- most planned Office Suite logger migration slices have already landed
- full-app verification has passed for the approved migration scope
- the main remaining work is optional runtime trace capture or future logging refinements

Treat each lane below as a follow-up refinement lane unless a new Office Suite surface is added later.

| Agent | Workstream | Owned Paths | Blocked Paths | Primary Hotspots | Expected Output | Done Criteria | Verification | Handoff |
|---|---|---|---|---|---|---|---|---|
| 1 | Logger Foundation + Route Migration | `lib/core/logging/**` | vendors, attendance, auth, messaging, payroll, integrations except allowed shared files | logger surface, metadata normalization, trace helpers, route logging, redaction polish | stable Office Suite logger foundation and route helpers | `OfficeSuiteLogger` is coherent, route logging is reusable, no legacy logger entry point remains in owned paths | `flutter analyze`, targeted tests if added | use prompt report format |
| 2 | Firestore + Vendors + Dashboard Coverage | `lib/modules/vendors/**`, `lib/screens/super_admin_dashboard.dart`, `lib/widgets/role_dashboard_with_modules.dart`, `lib/widgets/dashboard_scaffold.dart` | auth, HR, messaging, integrations, attendance internals except allowed shared files | vendors modal, dashboard KPI streams, module navigation, bid-eye entry points | parity logging across vendor and dashboard Firestore-heavy surfaces | owned Firestore reads/streams/writes emit consistent structured logs and navigation stays traceable | `flutter analyze`, targeted tests if added | use prompt report format |
| 3 | HTTP + Auth + Redaction Audit | `lib/main.dart`, `lib/services/auth_service.dart`, `lib/modules/integrations/**`, `lib/services/notification_sound.dart`, `lib/services/vetting_pricing_service.dart` | vendors, messaging, HR, attendance, dashboard shell except allowed shared files | bootstrap auth logs, API probe logs, header/token redaction, leftover debug output | uniform auth and HTTP log shape plus trusted redaction | auth/bootstrap and API probe flows use one structured log style and sensitive values are redacted | `flutter analyze`, targeted tests if added | use prompt report format |
| 4 | Attendance + HR + Messaging + Trace Proof | `lib/services/attendance_service.dart`, `lib/services/hr_payroll_service.dart`, `lib/services/messaging_service.dart`, `lib/modules/attendance/**`, `lib/modules/hr_reach/**`, `lib/modules/messaging/**`, `lib/modules/payslip/**` | auth internals, vendors, integrations, dashboard foundation except allowed shared files | stream subscribe/error coverage, attendance actions, HR inbox, messaging UI actions, trace proof | stronger state/service logging plus one documented end-to-end trace | one real Office Suite flow can be followed across route/UI/service logs and owned debug output is gone | `flutter analyze`, targeted tests if added, manual trace capture | use prompt report format |

## Shared Files Allowed For Any Agent

- `apps/office_suite/lib/core/logging/*.dart`
- `apps/office_suite/lib/widgets/role_dashboard_with_modules.dart`
- `apps/office_suite/lib/widgets/dashboard_scaffold.dart`
- `apps/office_suite/test/core/logging/*.dart`
- `apps/office_suite/architecture/OFFICE_SUITE_LOGGING_CHECKLIST.md`
- `E:\Get-Estimates\changelogs\office_suite\2026-07-08.md`

## Shared File Rule

- modify only what the owned lane strictly needs
- do not refactor another lane while inside your lane
- do not widen logging scope into homeowner, fabricator, admin-panel, or shared backend unless the lane explicitly requires it
