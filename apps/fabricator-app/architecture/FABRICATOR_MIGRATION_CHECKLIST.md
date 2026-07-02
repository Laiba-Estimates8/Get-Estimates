# Fabricator App Migration Checklist

Last updated: `2026-07-02`
App: `apps/fabricator-app`
Standard: GetEstimates Flutter architecture rules + feature-first clean architecture + MVVM via `Cubit`/`Bloc`

## Purpose

Use this file as the active migration control document for the fabricator app.

This file is the source of truth for:

- what has already been migrated
- what is still legacy
- what each agent can work on in parallel
- what must be checked before a slice is considered complete
- what notes must be recorded during every migration pass

## Locked Target Architecture

Every migrated fabricator slice must follow this path:

`page/widget -> Cubit/Bloc -> application use case -> domain repository contract -> data repository impl -> remote/local data source`

Every migrated feature should live under:

```text
lib/features/<feature>/
  application/usecases/
  data/datasources/
  data/models/
  data/mappers/
  data/repositories/
  domain/entities/
  domain/repositories/
  presentation/cubit/ or presentation/bloc/
  presentation/pages/
  presentation/widgets/
```

Shared code rules:

- `lib/core/` is infra only
- `lib/shared/` is reusable UI/value/helper territory only
- no feature business logic belongs in `core/`
- no page should call Firebase/Auth/Firestore/Storage/local persistence directly

## Migration Rules

Every agent must follow these rules:

- keep UI and route behavior stable unless explicitly approved
- do not change route names or route meaning
- move touched legacy logic into the owning feature instead of extending `core/fabricator`
- prefer incremental cutovers over giant rewrites
- add or update tests for every real migration slice
- run `flutter analyze`
- run `flutter test`
- update `changelogs/fabricator/2026-07-02.md`
- update root changelog only if the slice is shared or repo-wide

## Definition Of Done Per Slice

A slice is only complete when all items below are checked:

- [ ] Page no longer imports Firebase/Auth/Firestore/Storage directly
- [ ] Page no longer imports `core/fabricator/*` for feature behavior
- [ ] Page only renders UI and dispatches actions
- [ ] State is owned by a feature `Cubit` or `Bloc`
- [ ] Business actions are moved into `application/usecases/`
- [ ] Domain repository contracts exist in `domain/repositories/`
- [ ] Concrete repository implementation exists in `data/repositories/`
- [ ] Remote data source owns all Firebase/Firestore/Auth/Storage access
- [ ] Local data source exists when caching, drafts, or offline reads are needed
- [ ] DTO/data models do not leak into presentation state
- [ ] `GetIt` registrations exist for the new slice
- [ ] Tests were added or updated
- [ ] `flutter analyze` passed
- [ ] `flutter test` passed
- [ ] Changelog updated

## Current Status Snapshot

### Completed Or Mostly Completed

- [x] App bootstrap / `MaterialApp.router` / modular `GetIt`
- [x] Route names and typed payload helpers foundation
- [x] Bid-projects base slice with feed, submit, and bid chat Cubits/use cases
- [x] Auth draft and pending-phone local flow state moved behind feature layers
- [x] Profile feature migrated to feature data/domain/application/presentation stack
- [x] Messaging inbox and support live chat moved behind feature repositories, use cases, and Cubits

### Partially Migrated

- [ ] `features/auth`
  Notes:
  - pages still own OTP orchestration and direct auth error handling
  - startup/post-auth routing still depends on legacy user-state helpers

- [ ] `features/bid_projects`
  Notes:
  - still uses `core/fabricator/fabricator_access.dart`
  - some UI still opens bid chat through old helper paths

- [ ] `features/messaging`
  Notes:
  - support chat and inbox are migrated
  - help screen still needs review for full feature alignment

### High-Priority Remaining Legacy Areas

- [ ] `features/shell`
  Legacy signs:
  - `fabricator_interface_page.dart` still owns auth/profile/notification listeners
  - still imports `core/fabricator` bid/project/inspiration helpers

- [ ] `features/notifications`
  Legacy signs:
  - notification page has not been moved behind repository + Cubit ownership

- [ ] `features/inspiration_gallery`
  Legacy signs:
  - still uses `DesignWishlist.instance`
  - still uses `InspirationRepository`
  - still uses `inspiration_gallery_active_query`
  - still owns query/filter orchestration in pages

- [ ] `features/estimates`
  Legacy signs:
  - summary/save pages still use `SavedEstimatesStore.instance`
  - project save pages still use `SavedProjectsStore.instance`
  - some estimate pages still write Firestore notifications directly
  - category pages still depend on `core/fabricator/fabricator_category_map.dart`

- [ ] `features/shell/projects`
  Legacy signs:
  - still imports `fabricator_bid_projects_repository`
  - still imports `fabricator_project_feed`
  - still uses `SavedProjectsStore.instance`

## Legacy Inventory To Retire

These are not all deleted yet, but each must be either migrated or removed:

### `core/fabricator/`

- [ ] `design_wishlist.dart`
- [ ] `fabricator_access.dart`
- [ ] `fabricator_account_state.dart`
- [ ] `fabricator_bid_chat_navigation.dart`
- [ ] `fabricator_bid_engagement_store.dart`
- [ ] `fabricator_bid_projects_repository.dart`
- [ ] `fabricator_category_map.dart`
- [ ] `fabricator_project_feed.dart`
- [ ] `fabricator_submitted_bids_store.dart`
- [ ] `fabricator_user_state_repository.dart`
- [ ] `inspiration_gallery_active_query.dart`
- [ ] `inspiration_repository.dart`
- [ ] `inspiration_user_visible_tags.dart`
- [ ] `saved_estimates_store.dart`
- [ ] `saved_projects_store.dart`

Retired in this migration:

- [x] `fabricator_support_thread.dart`

## Parallel Workstreams

Use these workstreams to split migration across multiple agents.

Each workstream is designed to reduce merge collisions.

### Workstream A: Auth Completion

Owner files:

- `lib/features/auth/`
- related auth DI module
- auth router guards only when needed

Checklist:

- [ ] Add auth flow Cubits/Blocs for sign-in, phone entry, OTP, verification submit
- [ ] Remove page-owned OTP orchestration
- [ ] Remove remaining direct auth exception handling from pages
- [ ] Replace legacy user-state routing helper dependencies with feature-owned contracts
- [ ] Add auth Cubit tests

### Workstream B: Shell + Notifications

Owner files:

- `lib/features/shell/`
- `lib/features/notifications/`

Checklist:

- [ ] Create shell entities, repositories, use cases, Cubit/Bloc
- [ ] Move auth/profile/notification listeners out of `fabricator_interface_page.dart`
- [ ] Add notifications repository + Cubit
- [ ] Move unread badge ownership out of page layer
- [ ] Remove `core/fabricator` dependencies from shell pages/widgets

### Workstream C: Inspiration Gallery

Owner files:

- `lib/features/inspiration_gallery/`

Checklist:

- [ ] Add gallery/product/wishlist/filter entities
- [ ] Add remote/local data sources
- [ ] Add repository contracts + impls
- [ ] Replace `DesignWishlist.instance`
- [ ] Replace `InspirationRepository`
- [ ] Replace active-query globals
- [ ] Add gallery/detail Cubits

### Workstream D: Estimates Shared Stores

Owner files:

- `lib/features/estimates/`
- estimate DI module

Checklist:

- [ ] Create shared estimate entities for drafts, saved estimates, saved projects
- [ ] Add local data sources for saved estimates/projects
- [ ] Add repository contracts + impls
- [ ] Replace `SavedEstimatesStore.instance`
- [ ] Replace `SavedProjectsStore.instance`
- [ ] Replace page-owned save/delete operations with Cubits/use cases

### Workstream E: Estimate Publish Side Effects

Owner files:

- `features/estimates/main_gate`
- `features/estimates/safety_grills`
- `features/estimates/windows`
- `features/estimates/aluminum_panels`
- `features/estimates/preview`

Checklist:

- [ ] Move Firestore notification writes into remote data sources
- [ ] Add publish/save-project use cases
- [ ] Remove direct Firebase user reads from estimate pages
- [ ] Add Cubit coverage for save/publish flows

### Workstream F: Shell Projects / Saved Projects / Bid Feed Crossovers

Owner files:

- `features/shell/presentation/pages/fabricator_projects_page.dart`
- `features/shell/presentation/widgets/fabricator_my_project_card.dart`
- related project entities/repositories

Checklist:

- [ ] Remove `fabricator_bid_projects_repository` singleton usage
- [ ] Remove `fabricator_project_feed` usage from UI
- [ ] Move saved-project list ownership behind feature repositories and Cubits
- [ ] Replace old bid-chat navigation helper with typed route payload flow

## Recommended Execution Order

If only one agent is working:

1. Auth completion
2. Shell + notifications
3. Inspiration gallery
4. Estimates shared stores
5. Estimate publish side effects
6. Shell projects crossover cleanup

If multiple agents are working:

1. Agent 1 -> Workstream A
2. Agent 2 -> Workstream B
3. Agent 3 -> Workstream C
4. Agent 4 -> Workstream D
5. Agent 5 -> Workstream E
6. Agent 6 -> Workstream F

## Agent Handoff Template

Copy this block into an agent task:

```md
Workstream:
Files owned:
Goal:
Current legacy dependencies:
Target end state:
Tests required:
Do not touch:
Notes for changelog:
```

## Per-Agent Safety Rules

Each agent should lock to one workstream and avoid touching files owned by another agent unless required for DI registration or route wiring.

Allowed cross-cutting touch points:

- `lib/core/di/modules/*.dart`
- `lib/core/router/*.dart`
- `test/app/di/injection_test.dart`
- `changelogs/fabricator/2026-07-02.md`

When touching shared files:

- [ ] add only the registrations/routes needed for your slice
- [ ] do not refactor unrelated registrations
- [ ] do not revert another agent’s unfinished work

## Ongoing Notekeeping Checklist

Every agent should append these notes to their handoff or changelog draft:

- Date and slice name
- Files migrated
- Legacy imports removed
- Direct Firebase/local-storage calls removed from presentation
- New repository/use-case/Cubit classes added
- Tests added
- Verification commands run
- Remaining blockers

## Fast Acceptance Audit

Run these checks before calling a slice done:

```powershell
rg -n "FirebaseAuth|FirebaseFirestore|FirebaseStorage|LocalStorageService" lib/features
rg -n "core/fabricator" lib/features
flutter analyze
flutter test
```

Expected direction:

- the touched feature’s `presentation/` files should no longer appear in the Firebase/local-storage results
- the touched feature should stop appearing in `core/fabricator` import results

## Next Recommended Slice

If continuing immediately after this document:

- start with `Workstream B: Shell + Notifications`

Reason:

- it unlocks the biggest cluster of remaining cross-feature legacy listeners
- it reduces direct Firebase usage in the app shell
- it makes later inspiration and projects work much safer
