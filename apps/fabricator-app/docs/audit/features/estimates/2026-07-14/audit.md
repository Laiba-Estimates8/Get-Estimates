# Fabricator Estimates And Saved Work Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-008
Feature Scope: `features/estimates`

## Status

Overall status: **Amber**

## Strengths

- Estimate drafting, saved estimates, and saved projects are clearly modeled and locally persisted.
- This is one of the best local-first slices in the Fabricator app.
- The architecture around draft/save/watch state is clean and reusable.

## Findings

### 1. Remote publication semantics are weaker than the UI suggests

`publishSavedProject(...)` currently creates a notification, but does not publish a real marketplace project record.

### 2. Remote save failures are swallowed

`EstimatePublishRepositoryImpl` catches remote save/publish errors and only logs them. The caller does not get a failure result.

### 3. Placeholder entries are still mixed into saved-work screens

`FabricatorEstimatesPage` includes hard-coded base items and design items, which makes the screen appear fuller than the true user state.

## Workflow Read

Local drafting is strong. Remote truth and product semantics still need tightening.

## Recommended Next Actions

1. Make remote publish/save failures visible to callers.
2. Align backend writes with the actual user-facing promise of project posting/publication.
3. Remove hard-coded placeholder content from production-facing saved-work screens once empty states are acceptable.

## Evidence

- `apps/fabricator-app/lib/features/estimates/shared/data/repositories/estimate_publish_repository_impl.dart`
- `apps/fabricator-app/lib/features/estimates/shared/data/datasources/estimate_publish_remote_datasource.dart`
- `apps/fabricator-app/lib/features/estimates/shared/data/repositories/saved_estimates_repository_impl.dart`
- `apps/fabricator-app/lib/features/estimates/shared/data/repositories/saved_projects_repository_impl.dart`
- `apps/fabricator-app/lib/features/estimates/saved_estimates/presentation/pages/fabricator_estimates_page.dart`
