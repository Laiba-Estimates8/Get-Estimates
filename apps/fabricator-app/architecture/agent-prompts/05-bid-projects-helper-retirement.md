# Agent Prompt 05: Bid Projects Core Helper Retirement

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

- `apps/fabricator-app/lib/features/bid_projects/**`

## Blocked Paths

- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/shell/**`
- `apps/fabricator-app/lib/features/notifications/**`
- `apps/fabricator-app/lib/features/inspiration_gallery/**`
- `apps/fabricator-app/lib/features/estimates/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`

## Goal

Retire the remaining `core/fabricator` helper ownership from bid projects without touching shell-owned project pages.

Keep route behavior and visible bid flows stable.

## Current Legacy Hotspots

- `apps/fabricator-app/lib/features/bid_projects/presentation/pages/fabricator_project_bids_page.dart`
- `apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`

Current legacy dependencies:

- `core/fabricator/fabricator_bid_chat_navigation.dart`
- `core/fabricator/fabricator_access.dart`

## Required End State

- touched bid-project files stop depending on old core helper ownership
- bid chat opens through typed router payload flow from owned files
- access/helper behavior needed by bid projects is moved behind the feature or another allowed neutral location
- do not change shell pages from this lane

## Allowed Shared Files

- `apps/fabricator-app/lib/core/di/modules/bid_project_dependencies.dart`
- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/test/app/di/injection_test.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-03.md`

## Do Not Do

- do not touch shell pages even if they use similar helpers
- do not touch auth, notifications, inspiration_gallery, estimates, profile, or messaging
- do not refactor unrelated router/DI files
- if shell still depends on a helper you are retiring, only remove it from the bid-project lane and report the remaining shell blocker

## Required Tests

- bid-project regression tests for touched repository/use-case behavior
- update bid-chat navigation tests if route-opening ownership changes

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
