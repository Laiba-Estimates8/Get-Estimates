# Agent Prompt 04: Estimates Full Cutover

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

- `apps/fabricator-app/lib/features/estimates/**`

## Blocked Paths

- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/shell/**`
- `apps/fabricator-app/lib/features/notifications/**`
- `apps/fabricator-app/lib/features/inspiration_gallery/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`
- `apps/fabricator-app/lib/features/bid_projects/**`

## Goal

Finish the estimate migration by keeping both estimate shared infrastructure and estimate pages in one lane.

This lane owns:

- shared estimate state
- saved estimates/projects flows
- estimate publish side effects
- calculator summary/save pages that still mix old and new ownership

## Current Legacy Hotspots

- `apps/fabricator-app/lib/features/estimates/saved_estimates/presentation/pages/fabricator_estimates_page.dart`
- `apps/fabricator-app/lib/features/estimates/windows/presentation/pages/fabricator_window_estimate_details_page.dart`
- `apps/fabricator-app/lib/features/estimates/windows/presentation/pages/fabricator_window_estimate_summary_page.dart`
- `apps/fabricator-app/lib/features/estimates/main_gate/presentation/pages/fabricator_main_gate_estimate_page.dart`
- `apps/fabricator-app/lib/features/estimates/safety_grills/presentation/pages/fabricator_safety_grills_estimate_page.dart`
- `apps/fabricator-app/lib/features/estimates/aluminum_panels/presentation/pages/fabricator_aluminum_panels_summary_page.dart`
- `apps/fabricator-app/lib/features/estimates/preview/presentation/pages/fabricator_estimate_preview_page.dart`

Current advantage:

- `features/estimates/shared` already contains repositories, local data sources, publish side-effect data source, use cases, and Cubits
- `shared/config/fabricator_category_map.dart` is already the current category path where applicable

Current debt in owned paths:

- many pages still keep raw `Map<String, dynamic>` window or calculator draft state in the view
- several pages call Cubits directly via `getIt` from page methods instead of narrowing state ownership
- route handoff between estimate pages still uses raw `extra: {}` maps in several flows

## Required End State

- touched estimate pages use the existing shared estimate stack as their owner
- touched estimate pages stop keeping avoidable raw draft maps or mixing save/publish logic inline
- touched presentation stops owning publish side effects
- touched estimate pages remain visually and navigationally stable

## Allowed Shared Files

- `apps/fabricator-app/lib/core/di/modules/estimate_dependencies.dart`
- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/test/app/di/injection_test.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-03.md`

## Do Not Do

- do not touch auth, shell, notifications, inspiration_gallery, profile, messaging, or bid_projects
- do not move estimate-adjacent logic into another feature
- do not refactor shared DI/router beyond estimate needs

## Required Tests

- estimate shared-state tests
- save/publish use-case tests
- Cubit tests for touched estimate flows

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
