# Homeowner App Clean Architecture Migration Plan

This document is the source of truth for moving `apps/homeowner-app` to the target structure defined in [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md).

## Goal

Move the homeowner app from its current hybrid structure into feature-based clean architecture that matches the repo standard and follows the same direction already established in `apps/fabricator-app`.

## Target Outcomes

- `lib/features/` becomes the default home for homeowner business features.
- `lib/core/` keeps technical-only infrastructure.
- `lib/shared/` is introduced for reusable UI, validators, value objects, and app-level presentation helpers.
- `lib/data/`, `lib/presentation/`, and `lib/screens/` stop growing and are reduced feature by feature until they can be retired.
- Firebase, Firestore, Storage, and backend access stays inside feature data layers.
- UI flows move to BLoC or Cubit driven MVVM.
- Repositories become explicit contracts plus implementations, with offline-first shape where practical.

## Current State Summary

The homeowner app already has part of the target direction:

- `lib/app/`
- `lib/core/`
- `lib/shared/`
- `lib/features/auth`
- `lib/features/bid_projects`
- `lib/features/shell`
- initial slices under `features/profile`, `features/notifications`, `features/projects`, `features/messaging`, `features/inspiration_gallery`, `features/ai_chat`, `features/checkout`, `features/space_designer`, and `features/estimates/shared`

The homeowner app also still has legacy structure that conflicts with the target:

- `lib/data/`
- `lib/presentation/`
- `lib/screens/`
- business-heavy files inside `lib/core/auth` and `lib/core/home_owner`

This means the safest path is staged migration, not rewrite.

## Migration Status Snapshot

Status on `2026-07-06`:

- Partially migrated
- Not ready for legacy-folder deletion

Confirmed remaining legacy footprint:

- `lib/presentation/` still contains 71 files
- `lib/data/` still contains 7 files
- `lib/core/auth/` still contains 10 files
- `lib/core/home_owner/` still contains 30 files
- `lib/screens/` still contains 1 file

Meaning:

- The migration direction is working
- The migration is not complete
- Legacy folders must not be deleted yet

## Architecture Rules To Follow

- Use `features/<feature>/presentation` for screens, widgets, blocs, cubits, states, and view wiring.
- Use `features/<feature>/domain` for entities, value objects, and repository contracts.
- Use `features/<feature>/application` for use cases and orchestration actions.
- Use `features/<feature>/data` for datasources, DTOs, local models, mappers, and repository implementations.
- Keep `core/` technical only.
- Move reusable app-wide widgets into `shared/`, not `core/`.
- Keep Firebase contract changes at repo root if schema, rules, indexes, or storage policy change.

## Migration Principles

- Migrate one feature slice at a time.
- Do not pause product work for a big-bang rewrite.
- Every touched legacy screen should move closer to feature ownership.
- Add compatibility adapters only when needed to keep the app shipping.
- Prefer moving code, then simplifying code, then deleting old entry points after verification.

## Proposed Target Folder Shape

```text
apps/homeowner-app/lib/
├── app/
├── core/
├── shared/
└── features/
    ├── auth/
    ├── shell/
    ├── profile/
    ├── notifications/
    ├── messaging/
    ├── bid_projects/
    ├── inspiration_gallery/
    ├── ai_chat/
    ├── checkout/
    ├── projects/
    ├── estimates/
    │   ├── windows/
    │   ├── main_gate/
    │   ├── safety_grills/
    │   ├── aluminum_panels/
    │   ├── ceilings/
    │   ├── wardrobe_panels/
    │   ├── preview/
    │   └── saved_estimates/
    └── space_designer/
```

## Phase Plan

### Phase 0 - Freeze The Migration Rules

- Treat this file as the migration source of truth.
- Treat the coordination file as the source of truth for workstream ownership.
- Do not add new business logic to `lib/data/`, `lib/presentation/`, or `lib/screens/`.
- Do not add new feature behavior to `lib/core/auth` or `lib/core/home_owner` unless it is purely technical or temporary bridge code.

### Phase 1 - Baseline And Safety Rails

- Create `lib/shared/` with initial folders for widgets, validators, value objects, models, enums, and presentation helpers.
- Define homeowner feature inventory and map every legacy file to a target owner.
- Add a migration tracker table for each feature slice.
- Add architecture boundary linting or CI checks when the team is ready.

### Phase 2 - App Shell Alignment

- Audit `lib/app/`, router, navigation helpers, and app startup flow.
- Keep app-wide routing, theme, localization, and shell bootstrap in `app/` plus technical `core/`.
- Extract shell-specific business behavior into `features/shell/`.
- Move reusable route guards or auth-session readers to the smallest valid layer.

### Phase 3 - Auth Slice Stabilization

- Complete `features/auth` so homeowner auth is no longer split between `lib/presentation/pages/auth`, `lib/data/repositories/authentication_repository.dart`, and `lib/core/auth`.
- Create explicit auth domain contracts, use cases, repository implementation, and presentation state layer.
- Move session recovery, OTP flow orchestration, and auth resolution logic out of generic `core/auth` unless the remaining code is purely technical.
- Finish cutover before starting broad downstream feature migrations.

### Phase 4 - Shared UI And Utility Extraction

- Move reusable widgets from `lib/presentation/widgets` into `lib/shared/widgets` when they are truly cross-feature.
- Keep feature-specific widgets inside feature presentation folders.
- Move app-wide validators and reusable value formatting helpers into `shared/`.
- Leave technical services in `core/`.

### Phase 5 - Shell And Homeowner Surface Slices

- Introduce `features/shell` for dashboard shell, bottom navigation, protected route behavior, and homeowner main shell composition.
- Introduce `features/profile`, `features/notifications`, `features/messaging`, and `features/projects` from the current role pages.
- Move each page and its supporting state/store logic into its owning feature.

### Phase 6 - Estimate Domain Split

- Break the large homeowner estimate flow into feature sub-slices similar to the fabricator estimate layout.
- Candidate estimate sub-features:
  - `windows`
  - `main_gate`
  - `safety_grills`
  - `aluminum_panels`
  - `ceilings`
  - `wardrobe_panels`
  - `preview`
  - `saved_estimates`
- Move pricing services, estimate stores, PDF generation, and saved-estimate flows behind feature-owned contracts and data layers.

### Phase 7 - Bid Projects And Marketplace Alignment

- Expand the existing `features/bid_projects` slice until homeowner proposal listing, proposal detail, chat entry, accept, reject, and follow-up actions are fully owned there.
- Remove remaining bid-project dependencies from legacy `presentation/pages/roles` and `core/home_owner`.
- Keep any shared backend contract changes aligned with the root Firebase source of truth.

### Phase 8 - Inspiration, AI Chat, And Space Designer

- Create dedicated ownership for inspiration gallery, AI chat, and space designer flows.
- Move repositories, stores, and interaction state into feature layers.
- Keep image caching, generic storage, and technical clients in `core/` only when they are truly reusable and non-business-specific.

### Phase 9 - Legacy Retirement

- Delete empty or replaced code from:
  - `lib/screens/`
  - `lib/presentation/`
  - `lib/data/`
  - business-heavy areas of `lib/core/home_owner`
  - business-heavy areas of `lib/core/auth`
- Remove temporary adapters after each feature cutover is stable.

## Workstream Inventory

| Workstream | Target Owner | Primary Source Today | End State |
| --- | --- | --- | --- |
| App shell and router | `app/` + `features/shell` | `lib/app`, `lib/presentation/widgets` | stable shell composition |
| Auth | `features/auth` | `lib/presentation/pages/auth`, `lib/core/auth`, `lib/data/repositories` | fully feature-owned |
| Bid projects | `features/bid_projects` | mixed feature + role pages + `core/home_owner` | fully feature-owned |
| Profile and account | `features/profile` | role pages + stores | fully feature-owned |
| Notifications | `features/notifications` | role pages + `core/home_owner` helpers | fully feature-owned |
| Messaging and live chat | `features/messaging` | role pages + `core/home_owner` helpers | fully feature-owned |
| Inspiration gallery | `features/inspiration_gallery` | role pages + `core/home_owner` repository | fully feature-owned |
| AI chat | `features/ai_chat` | role pages + `core/services` | feature orchestration with technical client in `core/` |
| Estimates | `features/estimates/*` | large role pages + `core/home_owner` + `data/services` | modular estimate features |
| Checkout and payment proof | `features/checkout` | role pages + stores | fully feature-owned |
| Projects and saved items | `features/projects` | role pages + stores | fully feature-owned |
| Space designer | `features/space_designer` | role pages + `core/space_designer` | fully feature-owned |

## File Classification Rules

Use these rules during migration:

- If a file renders UI for one feature, move it under that feature's `presentation/`.
- If a file defines business action or workflow, move it under that feature's `application/use_cases/`.
- If a file defines business entity or repository contract, move it under that feature's `domain/`.
- If a file talks to Firebase, cache, local storage, remote API, or transforms payloads, move it under that feature's `data/`.
- If a file is technical and cross-feature, keep it in `core/`.
- If a file is reusable UI or reusable pure app helper, move it to `shared/`.

## Cutover Rules

- One feature cutover should preserve routing compatibility until the replacement is verified.
- Prefer replacing imports at the edges instead of massive internal rewrites.
- Delete or deprecate legacy entry points only after analyzer and smoke verification pass.
- If a migration changes shared backend contracts, pause and update root Firebase authority files first.

## Verification Standard Per Slice

- `dart analyze` for the touched homeowner app scope
- targeted unit or bloc tests where state logic is introduced
- router smoke check for moved pages
- manual QA of the touched homeowner user journey
- changelog update in `changelogs/homeowner/`
- repo-wide changelog update when the change is architectural or shared

## Definition Of Done

A homeowner feature slice is migrated when:

- UI no longer talks to Firebase or storage directly.
- Presentation is driven by Bloc or Cubit.
- Use cases exist for meaningful business actions.
- Repository contract and implementation are separated.
- Raw payload handling stays in data-layer models and mappers.
- New code does not extend legacy `lib/data/`, `lib/presentation/`, or `lib/screens/`.
- The feature has a clear owner path under `lib/features/`.

## Immediate Next Steps

1. Use the whole-app audit document to confirm what is still legacy.
2. Use the final migration and legacy-deletion plan to complete the remaining feature moves.
3. Do not delete `lib/data/`, `lib/presentation/`, `lib/screens/`, `core/auth`, or `core/home_owner` until the deletion gates are met.
4. Use the final migration prompt pack to run the remaining feature cutovers in controlled lanes.
