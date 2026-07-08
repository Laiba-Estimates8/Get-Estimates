# Fabricator Logging Follow-Up Dispatcher

Last updated: `2026-07-08`
App: `apps/fabricator-app`

Use this sheet to assign four non-communicating agents without rewriting context.
This dispatcher assumes the first-pass logger rollout already landed.

| Agent | Workstream | Owned Paths | Blocked Paths | Primary Hotspots | Expected Output | Done Criteria | Verification | Handoff |
|---|---|---|---|---|---|---|---|---|
| 1 | Logger Cleanup + Route Validation | `lib/core/logging/**` | feature repositories, auth internals, bid repositories, shell Cubits except shared router hooks | logger consistency, metadata normalization, route log event quality, redaction polish | cleaned logger surface and validated route log behavior | route logs stay consistent and logger helpers reduce duplication | `flutter analyze`, targeted test if added | use prompt report format |
| 2 | Firestore Coverage Gaps | `lib/features/bid_projects/**`, `lib/features/notifications/**` | auth, profile, messaging, shell internals except allowed shared files | bid-project edge cases, notifications repo parity, denied/empty query shape consistency | parity logging across remaining Firestore-heavy surfaces | all remaining owned Firestore paths log start/result/error consistently | `flutter analyze`, targeted tests if added | use prompt report format |
| 3 | HTTP Consolidation + Redaction Audit | `lib/features/auth/**`, `lib/features/profile/**`, `lib/features/messaging/**` | bid_projects, shell, notifications, inspiration_gallery, estimates | repeated HTTP logging patterns, sensitive field coverage, repository log consistency | more uniform HTTP/repository logging and redaction audit fixes | touched HTTP and repo paths follow one consistent request/response pattern | `flutter analyze`, targeted tests if added | use prompt report format |
| 4 | State Coverage + End-To-End Trace Proof | `lib/features/shell/**`, `lib/shared/presentation/bloc_observer/**` | bid_projects repository internals, auth internals, profile internals, messaging internals | shell Cubit semantics, UI action logs, final manual trace proof | stronger state logging coverage plus one documented trace walkthrough | one real flow can be followed across route, state, and repository logs | `flutter analyze`, targeted tests if added, manual trace capture | use prompt report format |

## Shared Files Allowed For Any Agent

- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/lib/core/di/modules/*.dart`
- `apps/fabricator-app/lib/core/services/*.dart`
- `apps/fabricator-app/test/app/di/injection_test.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

## Shared File Rule

- modify only what the owned lane strictly needs
- do not refactor another lane while inside your lane
- do not widen logging scope into homeowner or shared backend unless the lane explicitly requires it
