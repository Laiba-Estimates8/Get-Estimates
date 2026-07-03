# Fabricator Migration Dispatcher

Last updated: `2026-07-03`
App: `apps/fabricator-app`

Use this sheet to assign non-communicating agents without rewriting context.

| Agent | Workstream | Owned Paths | Blocked Paths | Primary Hotspots | Expected Output | Done Criteria | Verification | Handoff |
|---|---|---|---|---|---|---|---|---|
| 1 | Auth Completion | `lib/features/auth/**` | `shell`, `notifications`, `inspiration_gallery`, `estimates`, `profile`, `messaging`, `bid_projects` | auth OTP/sign-in/verification pages | auth Cubits/Blocs, use-case-driven presentation, reduced page-owned orchestration | touched auth pages render and dispatch only | `flutter analyze`, `flutter test` | use prompt report format |
| 2 | Shell + Notifications + Projects | `lib/features/shell/**`, `lib/features/notifications/**` | `auth`, `inspiration_gallery`, `estimates`, `profile`, `messaging`, `bid_projects` internals | shell dashboard, shell projects, unread badge, notifications page | shell/notification cleanup with one owner for badge + project surfaces | touched shell/notification pages stop owning listener/orchestration debt | `flutter analyze`, `flutter test` | use prompt report format |
| 3 | Inspiration Gallery | `lib/features/inspiration_gallery/**` | `auth`, `shell`, `notifications`, `estimates`, `profile`, `messaging`, `bid_projects` | gallery and product details pages | full page cutover to existing gallery data/domain/application stack | touched gallery pages stop depending on legacy wishlist/query helpers | `flutter analyze`, `flutter test` | use prompt report format |
| 4 | Estimates Full Cutover | `lib/features/estimates/**` | `auth`, `shell`, `notifications`, `inspiration_gallery`, `profile`, `messaging`, `bid_projects` | saved estimates/projects, summary pages, publish flows | estimate pages fully wired to existing shared estimate stack | touched estimate pages stop calling old stores or owning side effects | `flutter analyze`, `flutter test` | use prompt report format |
| 5 | Bid Projects Core Helper Retirement | `lib/features/bid_projects/**` | `auth`, `shell`, `notifications`, `inspiration_gallery`, `estimates`, `profile`, `messaging` | project bids page, bid-project repository, old helper imports | bid-project cleanup off old core helper ownership | touched bid-project files stop using old core helper paths | `flutter analyze`, `flutter test` | use prompt report format |

## Shared Files Allowed For Any Agent

- `lib/core/di/modules/*.dart`
- `lib/core/router/*.dart`
- `test/app/di/injection_test.dart`
- `changelogs/fabricator/2026-07-03.md`

## Shared File Rule

- modify only what the owned lane strictly needs
- do not refactor unrelated registrations, tests, or routes
- do not “clean up” another lane while inside your lane
