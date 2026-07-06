# Homeowner Migration Coordination Guide

This file exists so multiple chats can work on the homeowner architecture migration without colliding.

Read this file before making any homeowner migration change.

## Primary Inputs

- Master plan: [homeowner-clean-architecture-migration-plan.md](./homeowner-clean-architecture-migration-plan.md)
- Target standard: [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md)
- Repo Flutter rules: [flutter-architecture-rules.md](../../../../agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md)

## Coordination Rules

- Each chat must claim one workstream only.
- Each chat must edit only the files inside its assigned scope unless the master plan explicitly allows a shared touchpoint.
- If a chat needs a cross-workstream change, it must record the dependency in this file instead of making an unplanned grab across another lane.
- No chat may move Firebase schema, Firestore rules, Firestore indexes, Storage rules, or shared backend contracts unless that work is explicitly approved and coordinated at repo root.
- No chat may add new legacy code under `lib/data/`, `lib/presentation/`, or `lib/screens/`.

## Shared Touchpoints

These files are high-collision areas and should be edited by only one chat at a time:

- `apps/homeowner-app/lib/main.dart`
- `apps/homeowner-app/lib/app/app.dart`
- `apps/homeowner-app/lib/app/router/app_router.dart`
- `apps/homeowner-app/lib/app/app_navigator.dart`
- `apps/homeowner-app/lib/core/storage/local_storage_service.dart`
- `apps/homeowner-app/pubspec.yaml`

If a workstream needs one of these files, claim it in the tracker first.

## Workstream Boundaries

### Lane A - Auth

- Allowed:
  - `apps/homeowner-app/lib/features/auth/**`
  - temporary auth adapters in `apps/homeowner-app/lib/app/**`
- Avoid:
  - estimate pages
  - bid project files
  - generic shared widget extraction unless auth-specific

### Lane B - Shared UI Extraction

- Allowed:
  - `apps/homeowner-app/lib/shared/**`
  - reusable widget moves from `apps/homeowner-app/lib/presentation/widgets/**`
- Avoid:
  - feature business logic
  - routing changes
  - auth workflow logic

### Lane C - Shell, Navigation, And App Surface

- Allowed:
  - `apps/homeowner-app/lib/app/**`
  - `apps/homeowner-app/lib/features/shell/**`
  - shell-specific widgets currently under `lib/presentation/widgets`
- Avoid:
  - auth internals
  - estimate business rules
  - backend service changes

### Lane D - Bid Projects, Messaging, Notifications, Profile

- Allowed:
  - `apps/homeowner-app/lib/features/bid_projects/**`
  - new `features/messaging/**`
  - new `features/notifications/**`
  - new `features/profile/**`
- Avoid:
  - estimate calculators
  - auth files unless using stable contracts only

### Lane E - Estimates, Checkout, Projects, Space Designer, Inspiration

- Allowed:
  - `apps/homeowner-app/lib/features/estimates/**`
  - new `features/checkout/**`
  - new `features/projects/**`
  - new `features/space_designer/**`
  - new `features/inspiration_gallery/**`
  - new `features/ai_chat/**`
- Avoid:
  - auth files
  - app router ownership unless coordinated with Lane C

## Change Tracker Template

Copy this section when a chat starts work:

```md
## Active Claim

- Chat:
- Lane:
- Scope:
- Shared touchpoints claimed:
- Planned files:
- Blockers:
- Status:
```

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane B - Shared UI Extraction
- Scope: `apps/homeowner-app/lib/shared/**` and reusable widget moves from `apps/homeowner-app/lib/presentation/widgets/**`
- Shared touchpoints claimed: None
- Planned files: `responsive_page.dart`, `home_owner_nav_bar_metrics.dart`, `app_message_popup.dart`, `app_success_feedback.dart`, `firestore_image.dart`, `home_owner_back_title_header_row.dart`, `legal_dialog.dart`, `feet_text_input.dart`
- Blockers: Need to leave auth-specific and feature-specific widgets in place for their owning lanes
- Status: Completed

## Handoff Template

Use this when a chat finishes:

```md
## Handoff

- Chat:
- Lane:
- Completed:
- Remaining:
- Files changed:
- Verification:
- Follow-up for next chat:
```

## Merge Safety Rules

- Move files in small batches.
- Prefer compatibility wrappers during cutover.
- Run `dart analyze` on the touched homeowner scope before handoff.
- Update `changelogs/homeowner/YYYY-MM-DD.md` at the end of each lane session.
- Update `changelogs/YYYY-MM-DD.md` too when the change is architectural, shared, or multi-lane.

## Recommended Execution Order

1. Lane A - Auth stabilization
2. Lane B - Shared UI extraction baseline
3. Lane C - Shell and router alignment
4. Lane D - Bid projects plus communication features
5. Lane E - Estimates and remaining homeowner domain slices

## Stop Conditions

Stop and realign before continuing if:

- two chats need the same shared touchpoint file
- a migration requires Firebase contract changes
- a feature boundary is unclear
- a chat is about to create new logic in legacy folders

## Active Claim

- Chat: Codex current auth migration session
- Lane: Lane A - Auth
- Scope: `apps/homeowner-app/lib/features/auth/**` plus legacy homeowner auth pages and auth repository adapters needed for cutover
- Shared touchpoints claimed: none
- Planned files: feature auth repository contract and implementation, auth use cases, auth cubits, legacy auth page adapters, changelogs
- Blockers: none
- Status: completed

## Handoff

- Chat: Codex current auth migration session
- Lane: Lane A - Auth
- Completed: added a feature-owned homeowner auth repository contract and implementation, added homeowner auth phone-entry and OTP use cases, added homeowner auth cubits, converted the legacy authentication repository into a compatibility adapter, and wired the legacy signup, signin, and OTP pages to the new auth view-model layer as thin adapters
- Remaining: the guest auth sheet still owns more inline auth workflow than the main pages and should be migrated to the same cubit/use-case path in a follow-up auth slice
- Files changed: `apps/homeowner-app/lib/features/auth/**`, `apps/homeowner-app/lib/data/repositories/authentication_repository.dart`, homeowner legacy auth pages, and the auth-lane coordination record
- Verification: `dart analyze apps/homeowner-app/lib/features/auth apps/homeowner-app/lib/data/repositories/authentication_repository.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_four_phone_number.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_five_otp_verification.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_six_sign_in.dart`
- Follow-up for next chat: finish moving guest auth sheet orchestration out of inline widget code and migrate remaining auth support types from `core/auth` into feature-owned paths where safe

## Handoff

- Chat: Codex GPT-5
- Lane: Lane B - Shared UI Extraction
- Completed: Created the homeowner `lib/shared/` baseline, moved reusable responsive/layout helpers plus the shared feet formatter into `shared/presentation`, moved shared feedback, legal, image, and header widgets into `shared/widgets`, and updated homeowner imports to the new shared paths
- Remaining: Leave `phone_verification_status_dialog.dart`, `homeowner_auth_required_dialog.dart`, `estimates_logo_lockup.dart`, and shell-specific widgets in legacy locations until their owning lanes migrate them or confirm broader reuse
- Files changed: `apps/homeowner-app/lib/shared/**`, import updates across homeowner pages/widgets that depended on the moved shared UI files, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran `flutter analyze` in `apps/homeowner-app`; the current worktree now includes unrelated pre-existing analyzer failures in auth, notifications, projects, router, and estimate files from other in-flight lanes, but no stale imports remain from the shared UI moves after the final import sweep
- Follow-up for next chat: Lane C can now migrate shell widgets against `shared/presentation/responsive_page.dart`, and other lanes should import shared feedback/image/header widgets from `package:app/shared/widgets/**`

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane C - Shell, Navigation, And App Surface
- Scope: `apps/homeowner-app/lib/app/**`, new `apps/homeowner-app/lib/features/shell/**`, and shell-specific widgets currently under `apps/homeowner-app/lib/presentation/widgets/**`
- Shared touchpoints claimed: `apps/homeowner-app/lib/app/app.dart`, `apps/homeowner-app/lib/app/router/app_router.dart`, `apps/homeowner-app/lib/app/app_navigator.dart`
- Planned files: app shell/router files, new shell feature files, compatibility adapters for moved shell widgets, homeowner and repo changelogs
- Blockers: None
- Status: Completed

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane D - Bid Projects, Messaging, Notifications, Profile
- Scope: `apps/homeowner-app/lib/features/bid_projects/**`, new `apps/homeowner-app/lib/features/messaging/**`, new `apps/homeowner-app/lib/features/notifications/**`, new `apps/homeowner-app/lib/features/profile/**`
- Shared touchpoints claimed: None
- Planned files: feature-owned homeowner bid project pages, messaging repositories/cubits/pages, notifications repositories/cubits/pages, profile repositories/cubits/pages, thin compatibility wrappers in legacy role pages, homeowner and repo changelogs
- Blockers: Avoiding Lane C router ownership, so route cutover will happen through compatibility wrappers instead of router edits
- Status: In progress

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane E - Estimates, Checkout, Projects, Space Designer, Inspiration
- Scope: `apps/homeowner-app/lib/features/estimates/**`, new `apps/homeowner-app/lib/features/checkout/**`, new `apps/homeowner-app/lib/features/projects/**`, new `apps/homeowner-app/lib/features/space_designer/**`, new `apps/homeowner-app/lib/features/inspiration_gallery/**`, and new `apps/homeowner-app/lib/features/ai_chat/**`
- Shared touchpoints claimed: None
- Planned files: legacy estimate flow owners under `lib/presentation/pages/roles/**`, estimate and saved-item stores under `lib/core/home_owner/**`, pricing and AI helpers needed for feature-owned cutover, homeowner and repo changelogs
- Blockers: Must avoid app router ownership unless coordinated with Lane C
- Status: In progress

## Handoff

- Chat: Codex GPT-5
- Lane: Lane C - Shell, Navigation, And App Surface
- Completed: Created the canonical `features/shell` presentation slice for the homeowner shell, bottom navigation, protected route gate, and shell-host contracts; centralized shell route names and tab navigation helpers; updated `app_router.dart` to use the new shell-owned surfaces; and converted the old legacy shell widget files into compatibility exports so route imports remain stable during migration
- Remaining: `app/app.dart` and `app/app_navigator.dart` are still acceptable as app-layer bootstrap surfaces and did not require changes in this lane; downstream lanes can keep using the legacy widget import paths temporarily because they now re-export the shell-owned files
- Files changed: `apps/homeowner-app/lib/app/router/app_router.dart`, `apps/homeowner-app/lib/app/router/homeowner_shell_route_names.dart`, `apps/homeowner-app/lib/features/shell/**`, legacy shell widget adapters under `apps/homeowner-app/lib/presentation/widgets/`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran targeted `dart analyze` on the touched shell/router files and the compatibility adapters; analyzer returned `No issues found!`; a full `dart analyze` for `apps/homeowner-app` still reports unrelated pre-existing migration errors outside this lane
- Follow-up for next chat: Lane D and Lane E can import the shell widgets from `features/shell` directly when they touch those screens, but they do not need an immediate mass import rewrite because the adapters keep the current routes stable
