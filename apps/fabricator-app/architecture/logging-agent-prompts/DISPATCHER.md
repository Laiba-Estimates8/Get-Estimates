# Fabricator Logging Dispatcher

Last updated: `2026-07-08`
App: `apps/fabricator-app`

Use this sheet to assign four non-communicating agents without rewriting context.

| Agent | Workstream | Owned Paths | Blocked Paths | Primary Hotspots | Expected Output | Done Criteria | Verification | Handoff |
|---|---|---|---|---|---|---|---|---|
| 1 | Logging Foundation + Routing | `lib/core/logging/**` | feature repositories, auth internals, bid repositories, shell Cubits except shared router hooks | logger API, redaction, route observer, router logging hooks | reusable logger infrastructure and route logs | route transitions log with route name, path, and trace id | `flutter analyze`, targeted test if added | use prompt report format |
| 2 | Firestore Bids + Projects | `lib/features/bid_projects/**` | auth, profile, messaging, notifications, shell internals except allowed shared files | `firestore_bid_projects_repository.dart`, bid feed, submitted projects, Firestore stream logging | structured Firestore logs for bid and project flows | bid and project Firestore operations log start/result/error with query shape and duration | `flutter analyze`, targeted tests if added | use prompt report format |
| 3 | HTTP + Auth/Profile/Support | `lib/features/auth/**`, `lib/features/profile/**`, `lib/features/messaging/**` | bid_projects, shell, notifications, inspiration_gallery, estimates | auth network calls, profile fetches, support chat loads, shared HTTP client instrumentation | structured HTTP and repository logs for auth/profile/support | touched network and Firestore paths emit redacted request/response logs | `flutter analyze`, targeted tests if added | use prompt report format |
| 4 | State + Shell + Trace Verification | `lib/features/shell/**`, `lib/shared/presentation/bloc_observer/**` | bid_projects repository internals, auth internals, profile internals, messaging internals | shell Cubits, projects page state, BLoC observer, trace propagation verification | Cubit/BLoC state logs and shell integration with route/request trace flow | shell and state transitions log coherently and one end-to-end trace can be followed | `flutter analyze`, targeted tests if added | use prompt report format |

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
