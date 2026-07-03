# Fabricator Migration Dispatcher

Last updated: `2026-07-03`
App: `apps/fabricator-app`

Use this sheet to assign non-communicating agents without rewriting context.

| Agent | Workstream | Owned Paths | Blocked Paths | Primary Hotspots | Expected Output | Done Criteria | Verification | Handoff |
|---|---|---|---|---|---|---|---|---|
| 1 | Auth Completion | `lib/features/auth/**` | `shell`, `notifications`, `inspiration_gallery`, `estimates`, `profile`, `messaging`, `bid_projects` | auth OTP/sign-in/verification pages | auth Cubits/Blocs, use-case-driven presentation, reduced page-owned orchestration | touched auth pages render and dispatch only | `flutter analyze`, `flutter test` | use prompt report format |
| 2 | Shell + Notifications + Projects | `lib/features/shell/**`, `lib/features/notifications/**` | `auth`, `inspiration_gallery`, `estimates`, `profile`, `messaging`, `bid_projects` internals | shell dashboard, shell projects, unread badge, notifications page, raw route extras | shell/notification cleanup with one owner for badge + project surfaces | touched shell/notification pages stop owning lifecycle/orchestration debt and reduce raw route-map usage | `flutter analyze`, `flutter test` | use prompt report format |
| 3 | Inspiration Gallery | `lib/features/inspiration_gallery/**` | `auth`, `shell`, `notifications`, `estimates`, `profile`, `messaging`, `bid_projects` | gallery page, product details page, route payload cleanup, image warm-up orchestration | full page cutover to existing gallery data/domain/application stack | touched gallery pages reduce raw route-map usage and stop owning avoidable detail orchestration | `flutter analyze`, `flutter test` | use prompt report format |
| 4 | Estimates Full Cutover | `lib/features/estimates/**` | `auth`, `shell`, `notifications`, `inspiration_gallery`, `profile`, `messaging`, `bid_projects` | saved estimates/projects, summary pages, preview flow, raw draft maps, publish flows | estimate pages fully wired to existing shared estimate stack | touched estimate pages stop keeping avoidable raw draft maps or owning side effects | `flutter analyze`, `flutter test` | use prompt report format |
| 5 | Bid Projects Navigation + Repository Cleanup | `lib/features/bid_projects/**` | `auth`, `shell`, `notifications`, `inspiration_gallery`, `estimates`, `profile`, `messaging` | project bids page, bid chat navigation helper, bid-project repository, raw Firestore shaping | bid-project cleanup off presentation Firebase reads and repository escape hatches | touched bid-project files stop using presentation Firebase lookups and reduce singleton/raw shaping debt | `flutter analyze`, `flutter test` | use prompt report format |

## Shared Files Allowed For Any Agent

- `lib/core/di/modules/*.dart`
- `lib/core/router/*.dart`
- `test/app/di/injection_test.dart`
- `changelogs/fabricator/2026-07-03.md`

## Shared File Rule

- modify only what the owned lane strictly needs
- do not refactor unrelated registrations, tests, or routes
- do not “clean up” another lane while inside your lane
