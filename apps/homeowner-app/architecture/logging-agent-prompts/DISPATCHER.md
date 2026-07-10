# Homeowner Logging Dispatcher

Last updated: `2026-07-08`
App: `apps/homeowner-app`

Use this sheet to assign four non-communicating agents without rewriting context.
This dispatcher now acts as a follow-up dispatcher after the first homeowner logger rollout landed in the working tree.

| Agent | Workstream | Owned Paths | Blocked Paths | Primary Hotspots | Expected Output | Done Criteria | Verification | Handoff |
|---|---|---|---|---|---|---|---|---|
| 1 | Logger Polish + Route Consistency Audit | `lib/core/logging/**`, `lib/core/navigation/**` | feature-specific auth, projects, messaging, estimates, notifications internals except allowed shared files | `HomeownerLogger`, redaction helpers, app debug bridge, route-event naming, trace alignment | refined logger surface plus any remaining route or redaction cleanup | route logs stay consistent and logger helpers avoid duplication | `flutter analyze`, targeted tests if added | use prompt report format |
| 2 | Startup/Auth/Notification Follow-Up | `lib/main.dart`, `lib/app/startup/**`, `lib/features/auth/**`, `lib/core/services/notification_service.dart`, `lib/features/notifications/**` | projects, messaging center, estimates, shell internals except allowed shared files | leftover legacy auth strings, onboarding logs, notification edge-case parity, runtime verification notes | tighter structured coverage on remaining auth/startup/notification gaps | owned paths avoid noisy legacy-only logging where practical | `flutter analyze`, targeted tests if added | use prompt report format |
| 3 | Projects/Messaging/Estimate/Gallery Follow-Up | `lib/features/projects/**`, `lib/features/bid_projects/**`, `lib/features/messaging/**`, `lib/features/estimates/**`, `lib/features/inspiration_gallery/**`, `lib/core/images/**` | auth internals, shell route gate internals, profile internals except allowed shared files | remaining legacy gallery or estimate logs, event-family normalization, runtime verification notes | more consistent structured logging across remaining heavy surfaces | owned paths rely less on legacy bridge logs and more on explicit event families | `flutter analyze`, targeted tests if added | use prompt report format |
| 4 | State Coverage + Runtime Trace Follow-Up | `lib/features/shell/**`, `lib/features/profile/**`, `lib/shared/presentation/bloc_observer/**` | auth repository internals, notifications service internals, estimate repository internals | semantic Cubit event parity beyond the completed shell/profile/notifications work, live trace capture | stronger semantic state coverage plus one runtime trace artifact | one real homeowner flow can be demonstrated outside the existing automated profile and shell trace-proof tests | `flutter analyze`, targeted tests if added, manual or automated trace proof | use prompt report format |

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
