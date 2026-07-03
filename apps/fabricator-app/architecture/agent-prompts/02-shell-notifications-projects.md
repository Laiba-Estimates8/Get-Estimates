# Agent Prompt 02: Shell + Notifications + Projects

You are working in `E:\Get-Estimates` on `apps/fabricator-app`.

## Read First

- `E:\Get-Estimates\AGENTS.md`
- `E:\Get-Estimates\agent-rules-skills\MASTER_RULES.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\change-log-rules.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`
- `E:\Get-Estimates\apps\fabricator-app\architecture\FABRICATOR_MIGRATION_CHECKLIST.md`

## Repo / App Path

- Repo root: `E:\Get-Estimates`
- App root: `E:\Get-Estimates\apps\fabricator-app`

## Owned Paths

- `apps/fabricator-app/lib/features/shell/**`
- `apps/fabricator-app/lib/features/notifications/**`

## Blocked Paths

- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/inspiration_gallery/**`
- `apps/fabricator-app/lib/features/estimates/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`
- `apps/fabricator-app/lib/features/bid_projects/**`

## Goal

Complete the shell, notifications, and shell-projects cleanup in one lane so unread badge state, dashboard listeners, and project surfaces all get a single owner.

Keep route behavior and visible UI stable.

## Current Legacy Hotspots

- `apps/fabricator-app/lib/features/shell/presentation/pages/fabricator_interface_page.dart`
- `apps/fabricator-app/lib/features/shell/presentation/pages/fabricator_projects_page.dart`
- `apps/fabricator-app/lib/features/shell/presentation/widgets/fabricator_my_project_card.dart`
- `apps/fabricator-app/lib/features/shell/presentation/widgets/fabricator_bottom_nav.dart`
- `apps/fabricator-app/lib/features/notifications/presentation/pages/fabricator_notification_page.dart`
- `apps/fabricator-app/lib/features/shell/presentation/pages/fabricator_visualize_page.dart`
- `apps/fabricator-app/lib/features/shell/presentation/pages/fabricator_space_designer_page.dart`

Current debt in owned paths:

- `fabricator_interface_page.dart` still owns substantial lifecycle and orchestration behavior
- shell and notification routes still pass raw `extra: {}` maps in several places
- notification back navigation still reads `RouteArgs` directly in the page

## Required End State

- shell/dashboard presentation no longer owns excessive lifecycle/orchestration behavior
- shell project pages stay feature-owned and reduce page-level navigation plumbing
- unread badge state and notifications page behavior come from feature state, not ad hoc presentation logic
- touched shell/notification pages reduce raw route-map usage where typed payloads already exist or can be added safely

## Allowed Shared Files

- `apps/fabricator-app/lib/core/di/modules/shell_dependencies.dart`
- `apps/fabricator-app/lib/core/di/modules/notification_dependencies.dart`
- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/test/app/di/injection_test.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-03.md`

## Do Not Do

- do not touch auth, inspiration, estimates, profile, messaging, or bid-project internals
- do not “fix” bid-project repository internals from this lane
- do not refactor unrelated DI/router registrations
- if a dependency is owned by `bid_projects`, stop and report the blocker instead of crossing lanes

## Required Tests

- shell Cubit/Bloc tests
- notifications Cubit tests
- any updated widget tests needed for shell or notifications pages

## Required Verification Commands

- `flutter analyze`
- `flutter test`

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-03.md`

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Legacy imports removed:
Direct Firebase/local-storage calls removed from presentation:
New repositories/use cases/Cubits added:
Tests added or updated:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
