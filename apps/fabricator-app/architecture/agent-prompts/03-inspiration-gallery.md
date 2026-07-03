# Agent Prompt 03: Inspiration Gallery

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

- `apps/fabricator-app/lib/features/inspiration_gallery/**`

## Blocked Paths

- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/shell/**`
- `apps/fabricator-app/lib/features/notifications/**`
- `apps/fabricator-app/lib/features/estimates/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`
- `apps/fabricator-app/lib/features/bid_projects/**`

## Goal

Finish the inspiration gallery migration so the gallery and product-detail pages fully consume the existing feature repositories, use cases, and Cubits instead of owning legacy wishlist/query/helper behavior.

Keep visible UI and route behavior stable.

## Current Legacy Hotspots

- `apps/fabricator-app/lib/features/inspiration_gallery/presentation/pages/fabricator_inspiration_gallery_page.dart`
- `apps/fabricator-app/lib/features/inspiration_gallery/presentation/pages/fabricator_inspiration_product_details_page.dart`
- `apps/fabricator-app/lib/features/inspiration_gallery/presentation/cubit/inspiration_gallery_cubit.dart`
- `apps/fabricator-app/lib/features/inspiration_gallery/presentation/cubit/inspiration_product_details_cubit.dart`

Current debt in owned paths:

- gallery page initializes feature state from `RouteArgs` in the view layer
- product details still uses `Map<String, dynamic>` route arguments
- product details page still owns too much image warming and initialization orchestration
- typed payload cleanup is incomplete even though feature structure already exists

## Required End State

- touched gallery pages stop acting as the source of truth for filter/detail route context
- page-level orchestration is pushed into existing feature Cubits/use cases
- touched presentation reduces raw route-map usage and detail-page initialization work
- no new feature business logic is added to `core/` or `shared/`

## Allowed Shared Files

- `apps/fabricator-app/lib/core/di/modules/inspiration_dependencies.dart`
- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/test/app/di/injection_test.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-03.md`

## Do Not Do

- do not touch auth, shell, notifications, estimates, profile, messaging, or bid_projects
- do not refactor unrelated shared/router/DI files
- if another feature’s dependency blocks you, stop and report the blocker

## Required Tests

- gallery Cubit tests
- repository/use-case tests for any moved orchestration
- update widget tests only if needed for migrated gallery behavior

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
