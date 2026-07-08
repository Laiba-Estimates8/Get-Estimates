# Homeowner Logging Dispatcher

Last updated: `2026-07-08`
App: `apps/homeowner-app`

Use this sheet to assign four non-communicating agents without rewriting context.
This dispatcher assumes the homeowner logger migration is being introduced now and that visible homeowner behavior must stay unchanged.

| Agent | Workstream | Owned Paths | Blocked Paths | Primary Hotspots | Expected Output | Done Criteria | Verification | Handoff |
|---|---|---|---|---|---|---|---|---|
| 1 | Logger Foundation + Route Logging | `lib/core/logging/**`, `lib/core/navigation/**` | feature-specific auth, projects, messaging, estimates, notifications internals except allowed shared files | `HomeownerLogger`, redaction helpers, app debug bridge, named-route logging, protected-route blocked logs | one shared homeowner logger plus route logging around `onGenerateRoute` | homeowner logs are colored and route events stay consistent | `flutter analyze`, targeted tests if added | use prompt report format |
| 2 | Startup + Auth + Notifications | `lib/main.dart`, `lib/app/startup/**`, `lib/features/auth/**`, `lib/core/services/notification_service.dart`, `lib/features/notifications/**` | projects, messaging center, estimates, shell internals except allowed shared files | bootstrap errors, OTP request/result/error logs, auth gate resume flow, notification payload routing and token persistence | structured startup/auth/notification logs through `HomeownerLogger` | OTP and notification paths no longer rely on raw debug logging | `flutter analyze`, targeted tests if added | use prompt report format |
| 3 | Projects + Messaging + Estimates + Gallery | `lib/features/projects/**`, `lib/features/bid_projects/**`, `lib/features/messaging/**`, `lib/features/estimates/**`, `lib/features/inspiration_gallery/**`, `lib/core/images/**` | auth internals, shell route gate internals, profile internals except allowed shared files | homeowner projects, bid view, messaging center, estimate save/post/delete/share, gallery and image failures | structured repository/service logging on the heavy homeowner surfaces | owned data and service paths emit useful structured logs with redaction | `flutter analyze`, targeted tests if added | use prompt report format |
| 4 | State Coverage + Shell/Profile + Trace Proof | `lib/features/shell/**`, `lib/features/profile/**`, `lib/shared/presentation/bloc_observer/**` | auth repository internals, notifications service internals, estimate repository internals | homeowner Bloc observer, shell UI actions, profile flows, final trace proof test | state logging coverage plus one end-to-end homeowner trace proof | one real homeowner flow can be followed across route, UI, state, and repository or service logs | `flutter analyze`, targeted tests if added, manual or automated trace proof | use prompt report format |

## Shared Files Allowed For Any Agent

- `apps/homeowner-app/lib/app/router/*.dart`
- `apps/homeowner-app/lib/core/utils/app_debug_log.dart`
- `apps/homeowner-app/lib/app/app.dart`
- `apps/homeowner-app/test/**` only for the narrowest verification needed
- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Shared File Rule

- modify only what the owned lane strictly needs
- do not refactor another lane while inside your lane
- do not widen logging scope into fabricator, office suite, or shared backend contracts
