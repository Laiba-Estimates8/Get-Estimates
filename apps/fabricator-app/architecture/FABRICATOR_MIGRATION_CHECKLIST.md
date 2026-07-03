# Fabricator Migration Checklist

Last updated: `2026-07-03`
App: `apps/fabricator-app`
Standard: GetEstimates Flutter architecture rules + feature-first clean architecture + MVVM via `Cubit`/`Bloc`

## Purpose

Use this file as the active migration control document for the fabricator app.

It is the source of truth for:

- current migration status by feature
- the remaining legacy ownership still inside presentation
- independent workstreams for non-communicating agents
- definition of done for each migration slice
- the minimum note-keeping and verification rules for every agent

## Locked Architecture Path

Every migrated fabricator slice must follow:

`page/widget -> Cubit/Bloc -> application/usecase -> domain repository contract -> data repository impl -> remote/local data source`

Target feature layout:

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

Hard boundaries:

- `lib/core/` is infra only
- `lib/shared/` is reusable UI/value/helper territory only
- feature business logic must not live in `core/`
- pages must not call Firebase/Auth/Firestore/Storage/local persistence directly
- touched legacy logic should move into the owning feature instead of extending `core/fabricator`

## Migration Rules

Every migration agent must follow these rules:

- keep UI, route names, route payload meaning, and visible flows stable unless explicitly approved
- prefer incremental cutovers over broad rewrites
- add or update tests for every real migration slice
- run `flutter analyze`
- run `flutter test`
- update `changelogs/fabricator/2026-07-03.md`
- update `changelogs/2026-07-03.md` only if the work is shared, repo-wide, or rules-related
- if Firebase-backed flows change actual config/rules/indexes, review root Firebase files before finishing

## Definition Of Done Per Slice

A migration slice is only complete when all items below are true for the owned lane:

- [ ] Touched presentation files no longer import Firebase/Auth/Firestore/Storage directly
- [ ] Touched presentation files no longer import `core/fabricator/*` for feature behavior
- [ ] Page code only renders and dispatches
- [ ] State is owned by a feature `Cubit` or `Bloc`
- [ ] Business actions live in `application/usecases/`
- [ ] Domain repository contracts exist in `domain/repositories/`
- [ ] Repository implementations exist in `data/repositories/`
- [ ] Remote data source owns Firebase/Auth/Firestore/Storage access
- [ ] Local data source exists where cache, drafts, restore, or offline-first reads matter
- [ ] DTO/data models do not leak into presentation state
- [ ] `GetIt` registrations exist for the new slice
- [ ] Tests were added or updated
- [ ] `flutter analyze` passed
- [ ] `flutter test` passed
- [ ] App changelog updated

## Current Status By Feature

### Auth

Status: `partial`

What is already in place:

- `application/data/domain/presentation` structure exists
- auth draft and pending-phone flow state are behind feature layers
- sign-in and OTP-related use cases already exist

Remaining debt:

- pages still own too much OTP and sign-in orchestration
- presentation still has auth-specific exception mapping/helpers
- startup/post-auth route resolution still depends on legacy user-state helpers

Primary hotspots:

- `lib/features/auth/presentation/pages/login_signup_page_four_phone_number.dart`
- `lib/features/auth/presentation/pages/login_signup_page_five_otp_verification.dart`
- `lib/features/auth/presentation/pages/login_signup_page_six_sign_in.dart`
- `lib/features/auth/presentation/pages/fabricator_verification_page.dart`

### Bid Projects

Status: `partial`

What is already in place:

- feed, submit, and bid chat base architecture exists
- Cubits/use cases/repository contract wiring already exists

Remaining debt:

- bid chat presentation navigation still resolves vendor identity with `FirebaseAuth.instance`
- repository implementation still keeps a static singleton escape hatch and heavy raw Firestore shaping
- route payload cleanup is incomplete in bid-project-adjacent flows

Primary hotspots:

- `lib/features/bid_projects/presentation/pages/fabricator_project_bids_page.dart`
- `lib/features/bid_projects/presentation/navigation/open_bid_chat.dart`
- `lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`

### Messaging

Status: `strong for current slice`

What is already in place:

- inbox and support live chat are behind repositories, use cases, and Cubits
- local snapshot caching exists

Remaining debt:

- help screen still uses raw route extras for the live-chat handoff
- route payload typing can still be tightened, but the main inbox and live support flows are already feature-owned

Primary hotspots:

- `lib/features/messaging/presentation/pages/fabricator_help_page.dart`

### Profile

Status: `migrated for current slice`

What is already in place:

- profile load/edit/logout/delete-account flows are behind feature data/domain/application/presentation layers

Rule:

- keep `profile` out of active work unless it blocks another lane
- minor singleton cleanup still exists around `AppThemeController.instance`, but do not assign profile as an active lane unless it becomes a blocker

### Shell

Status: `partial`

What is already in place:

- shell feature folders, repositories, use cases, and Cubits already exist

Remaining debt:

- dashboard shell presentation still owns too much lifecycle and orchestration behavior
- shell pages still pass raw route-extra maps instead of consistently using typed payloads
- shell project surfaces are feature-owned now, but the top-level page remains too stateful

Primary hotspots:

- `lib/features/shell/presentation/pages/fabricator_interface_page.dart`
- `lib/features/shell/presentation/pages/fabricator_projects_page.dart`
- `lib/features/shell/presentation/widgets/fabricator_my_project_card.dart`
- `lib/features/shell/presentation/widgets/fabricator_bottom_nav.dart`

### Notifications

Status: `partial`

What is already in place:

- folders, repository layer, and `NotificationsCubit` already exist

Remaining debt:

- shell unread badge and notifications page behavior still need a single consistent typed-navigation owner
- notification back-navigation still depends on `RouteArgs`

Primary hotspots:

- `lib/features/notifications/presentation/pages/fabricator_notification_page.dart`
- shell badge surfaces under `features/shell`

### Inspiration Gallery

Status: `partial`

What is already in place:

- application/data/domain/presentation structure exists
- gallery/detail Cubits and repositories exist

Remaining debt:

- gallery and details still lean on raw route-argument maps instead of fully typed payloads
- product details page still owns too much initialization, image warming, and page orchestration
- gallery page still initializes feature state from `RouteArgs` in the view layer

Primary hotspots:

- `lib/features/inspiration_gallery/presentation/pages/fabricator_inspiration_gallery_page.dart`
- `lib/features/inspiration_gallery/presentation/pages/fabricator_inspiration_product_details_page.dart`

### Estimates

Status: `partial`

What is already in place:

- `features/estimates/shared` already contains repositories, data sources, use cases, and Cubits
- `shared/config/fabricator_category_map.dart` is already the current category path where relevant

Remaining debt:

- many estimate pages still keep raw `Map<String, dynamic>` draft state in presentation
- several estimate pages call feature Cubits directly from the page through `getIt` instead of scoping state ownership more cleanly
- raw route-extra maps still drive window, grills, and preview flows
- save and publish flows are partly migrated, but page orchestration is still too heavy

Primary hotspots:

- `lib/features/estimates/saved_estimates/presentation/pages/fabricator_estimates_page.dart`
- `lib/features/estimates/main_gate/presentation/pages/fabricator_main_gate_estimate_page.dart`
- `lib/features/estimates/safety_grills/presentation/pages/fabricator_safety_grills_estimate_page.dart`
- `lib/features/estimates/windows/presentation/pages/fabricator_window_estimate_details_page.dart`
- `lib/features/estimates/windows/presentation/pages/fabricator_window_estimate_summary_page.dart`
- `lib/features/estimates/aluminum_panels/presentation/pages/fabricator_aluminum_panels_summary_page.dart`
- `lib/features/estimates/preview/presentation/pages/fabricator_estimate_preview_page.dart`

## Active Legacy Inventory

### Remaining `core/fabricator` dependencies still referenced by active features

- Current scan result: no active `core/fabricator` imports remain under `lib/features/**`
- This is progress, not completion; the remaining debt has shifted from old helper imports to route-map, presentation-orchestration, and raw-model ownership issues

### Legacy helpers already retired from active work

- `fabricator_support_thread.dart` is retired from the active checklist

### Legacy patterns still present outside `core/fabricator`

- auth presentation still uses `RouteArgs`, widget lifecycle hooks, and page-owned verification dialog orchestration
- bid-project presentation still contains a direct Firebase auth read in `presentation/navigation/open_bid_chat.dart`
- shell and notifications still pass raw `extra: {}` maps in several routes
- messaging help still uses a raw route-extra handoff to live chat
- inspiration pages still own too much route parsing and detail-page image orchestration
- estimate pages still keep raw draft maps and route-map mutation in presentation
- profile keeps minor theme-controller singleton usage, but the feature is otherwise migrated for the current slice

## Independent Workstreams

These workstreams are intentionally sized for agents that do **not** communicate with one another.

### Workstream 1: Auth Completion

Owns:

- `lib/features/auth/**`
- minimal auth-related DI/router edits only if required

Must not own:

- shell
- notifications
- inspiration gallery
- estimates
- profile
- messaging
- bid-project cleanup outside auth routing contracts

Goals:

- finish auth presentation ownership
- move remaining OTP/sign-in/verification flow behavior out of pages
- reduce page-level auth exception handling

### Workstream 2: Shell + Notifications + Projects

Owns:

- `lib/features/shell/**`
- `lib/features/notifications/**`

Must not own:

- auth
- inspiration gallery
- estimates
- profile
- messaging
- bid_projects internals except route/contract usage from shell-owned pages

Goals:

- one agent owns all shell surfaces, unread badge behavior, shell project pages, and notifications together
- remove dashboard lifecycle/orchestration debt
- replace remaining raw route-extra map usage in shell and notifications where practical
- keep shell projects and unread-badge ownership in one lane so navigation and badge work do not collide

### Workstream 3: Inspiration Gallery

Owns:

- `lib/features/inspiration_gallery/**`

Must not own:

- auth
- shell
- notifications
- estimates
- profile
- messaging
- bid_projects

Goals:

- complete the gallery/detail page cutover to existing feature repositories/use cases/Cubits
- retire remaining legacy wishlist/query/helper ownership from presentation

### Workstream 4: Estimates Full Cutover

Owns:

- `lib/features/estimates/**`

Must not own:

- auth
- shell
- notifications
- inspiration gallery
- profile
- messaging
- bid_projects

Goals:

- keep estimate shared repos/stores and estimate pages in one lane
- finish page cutover to the already-built `features/estimates/shared` stack
- remove remaining old store usage and presentation-owned side effects

### Workstream 5: Bid Projects Navigation + Repository Cleanup

Owns:

- `lib/features/bid_projects/**`

Must not own:

- auth
- shell
- notifications
- inspiration gallery
- estimates
- profile
- messaging

Goals:

- remove the presentation-level Firebase auth lookup from bid chat navigation
- continue typed router payload cleanup for bid-project surfaces
- reduce repository singleton and raw Firestore-shaping debt without crossing into shell-owned pages

## Per-Agent Safety Rules

Every agent must treat the other four workstreams as blocked.

Rules:

- do not touch another lane’s owned feature paths
- do not refactor shared DI/router files beyond the registrations/routes required for your slice
- do not migrate adjacent pages outside your owned lane
- do not delete legacy helpers unless all references in your owned lane are removed
- if a required dependency is owned by another lane, stop and report the blocker instead of crossing boundaries
- if Firebase-backed flows are touched, do not edit root Firebase files unless the slice changes actual config/rules/indexes

Allowed shared files for every agent:

- `lib/core/di/modules/*.dart`
- `lib/core/router/*.dart`
- `test/app/di/injection_test.dart`
- `changelogs/fabricator/2026-07-03.md`

## Note-Keeping Template

Every agent should append these notes to its handoff:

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

## Fast Acceptance Audit

Run these commands before calling a slice done:

```powershell
rg -n "FirebaseAuth|FirebaseFirestore|FirebaseStorage|LocalStorageService" lib/features
rg -n "core/fabricator" lib/features
flutter analyze
flutter test
```

Expected direction:

- the touched feature’s `presentation/` files should no longer appear in the Firebase/local-storage results
- the touched feature should stop appearing in `core/fabricator` import results
- the touched feature should reduce or remove raw `RouteArgs` and `extra: {}` usage where a typed payload already exists or can be safely introduced

## Next Recommended Slice

If continuing immediately:

- start with `Workstream 2: Shell + Notifications + Projects`

Reason:

- it owns the densest remaining cluster of shell-level listener/orchestration debt
- it removes the biggest overlap risk for non-communicating agents
- it makes later inspiration and bid-project cleanup safer
