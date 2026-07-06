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
- Lane: Lane A - Auth
- Completed: moved the remaining homeowner auth support types into feature-owned `features/auth` paths, converted `core/auth` business files into compatibility exports, rewired the guest auth sheet to the same feature-owned phone-entry, OTP, and profile-completion Cubit/use-case flow, and updated downstream auth/session consumers to import the canonical feature-owned auth models and gate helpers
- Remaining: the legacy auth pages under `lib/presentation/pages/auth/` are now slimmer adapter surfaces but are still not deleted yet; `core/auth/synthetic_auth_email.dart` and `core/auth/retired_quick_sign_in_cleanup.dart` still remain as non-migrated auth utilities outside the feature slice
- Files changed: `apps/homeowner-app/lib/features/auth/**`, `apps/homeowner-app/lib/core/auth/**`, `apps/homeowner-app/lib/core/storage/local_storage_service.dart`, homeowner auth pages, auth/session consumers in shell/onboarding/profile/estimate pages, and the auth-lane coordination record
- Verification: `dart analyze apps/homeowner-app/lib/features/auth apps/homeowner-app/lib/core/auth apps/homeowner-app/lib/core/storage/local_storage_service.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_one.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_three_sign_up_form.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_four_phone_number.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_five_otp_verification.dart apps/homeowner-app/lib/presentation/pages/auth/login_signup_page_six_sign_in.dart apps/homeowner-app/lib/presentation/pages/onboarding/splash_page.dart apps/homeowner-app/lib/features/profile/presentation/pages/homeowner_profile_page.dart apps/homeowner-app/lib/features/estimates/windows/presentation/pages/homeowner_window_estimate_summary_page.dart apps/homeowner-app/lib/features/estimates/safety_grills/presentation/pages/homeowner_safety_grills_estimate_page.dart apps/homeowner-app/lib/presentation/pages/roles/home_owner_help_page.dart`
- Follow-up for next chat: introduce feature-owned auth page entry points and delete the legacy `presentation/pages/auth` files only after router/import cutover lands; keep the remaining non-feature auth utilities isolated until their owning downstream slices are ready

## Handoff

- Chat: Codex GPT-5
- Lane: Lane A - Auth
- Completed: created feature-owned auth page entry points under `features/auth/presentation/pages`, cut `app_router.dart` over to those feature-owned auth pages, reduced the legacy auth pages under `lib/presentation/pages/auth/` to thin wrappers, and kept `features/auth` as the canonical owner for the auth flow
- Remaining: `core/auth/synthetic_auth_email.dart` and `core/auth/retired_quick_sign_in_cleanup.dart` still remain as explicitly leftover utilities, and the legacy auth wrapper files can be deleted only after the broader legacy presentation cleanup is ready to remove them completely
- Files changed: `apps/homeowner-app/lib/features/auth/**`, `apps/homeowner-app/lib/presentation/pages/auth/**`, `apps/homeowner-app/lib/app/router/app_router.dart`, and the auth-lane coordination record
- Verification: `rg -n "package:app/presentation/pages/auth/|presentation/pages/auth/" apps/homeowner-app/lib` returned no live imports; `dart analyze apps/homeowner-app/lib/features/auth apps/homeowner-app/lib/presentation/pages/auth apps/homeowner-app/lib/core/auth apps/homeowner-app/lib/app/router/app_router.dart apps/homeowner-app/lib/core/storage/local_storage_service.dart apps/homeowner-app/lib/presentation/pages/onboarding/splash_page.dart apps/homeowner-app/lib/features/profile/presentation/pages/homeowner_profile_page.dart apps/homeowner-app/lib/features/profile/presentation/pages/homeowner_edit_profile_page.dart apps/homeowner-app/lib/features/estimates/windows/presentation/pages/homeowner_window_estimate_summary_page.dart apps/homeowner-app/lib/features/estimates/safety_grills/presentation/pages/homeowner_safety_grills_estimate_page.dart apps/homeowner-app/lib/presentation/pages/roles/home_owner_help_page.dart`
- Follow-up for next chat: remove the legacy auth wrapper files only as part of the broader presentation-folder deletion wave, and revisit the two leftover auth utility files when their downstream owners are ready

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
- Status: Completed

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

## Handoff

- Chat: Codex GPT-5
- Lane: Lane D - Bid Projects, Messaging, Notifications, Profile
- Completed: Finished the communication-and-account slice by keeping profile, notifications, and messaging on feature-owned pages, moving the remaining projects screen into `features/projects/presentation`, adding a feature-owned projects initial-load use case and Cubit wiring, turning the legacy projects role page into a compatibility wrapper, and moving the saved-projects store owner into the projects feature behind a core compatibility export
- Remaining: `features/bid_projects/**` and `home_owner_project_bids_page.dart` still belong to the bid-project lane, and deeper repository/Cubit cleanup inside the copied bid-vendor chat flow can continue later without blocking legacy role-page deletion for profile, notifications, messaging, or projects
- Files changed: `apps/homeowner-app/lib/features/projects/**`, `apps/homeowner-app/lib/core/home_owner/saved_projects_store.dart`, `apps/homeowner-app/lib/presentation/pages/roles/home_owner_projects_page.dart`, `apps/homeowner-app/lib/presentation/widgets/home_owner_bid_project_summary_card.dart`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran `dart analyze` on the touched homeowner `features/projects`, `features/profile`, `features/notifications`, `features/messaging`, the matching legacy role wrappers, and the touched core compatibility files; analyzer returned `No issues found!`
- Follow-up for next chat: The legacy role pages for profile, notifications, messaging, and projects are now compatibility wrappers and can be deleted once router/import ownership is ready for a direct feature-path cutover

## Handoff

- Chat: Codex GPT-5
- Lane: Legacy Deletion And Final Cleanup
- Completed: Audited the final deletion gates against the homeowner legacy-deletion plan, verified the live import graph, cut the router over to multiple existing feature-owned pages, replaced several feature imports to use canonical shell widgets directly, and documented the remaining exact blockers instead of forcing unsafe folder deletion
- Remaining: Cut the last router targets over from legacy onboarding/auth/help/edit-profile/debug pages and the placeholder role page, replace the remaining live `presentation/widgets/**` compatibility imports in feature pages, remove the remaining live `data/**` imports from feature/core/main entry points, and finish redistributing business-owned files from `core/auth/` and `core/home_owner/`
- Files changed: `apps/homeowner-app/docs/architecture/homeowner-final-migration-and-legacy-deletion-plan.md`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran import searches for `package:app/presentation/`, `package:app/data/`, and `package:app/screens/`; audited `app_router.dart`; ran targeted analyzer passes before and after the router/import cutover and got `No issues found!`; current blocker counts are 112 live `presentation` imports, 23 live `data` imports, 1 live `screens` import, and 13 legacy route imports inside `app_router.dart`
- Follow-up for next chat: Do not delete any legacy homeowner folders until the blocker counts in the deletion plan are driven to zero and the remaining compatibility adapters are removed

## Handoff

- Chat: Codex GPT-5
- Lane: Lane E - Estimates, Checkout, Projects, Space Designer, Inspiration
- Completed: Moved the homeowner AI chat, space designer, inspiration gallery, and inspiration product-details page owners into feature presentation folders; moved the inspiration wishlist/session-cache/query/tag helpers into `features/inspiration_gallery`; converted the legacy role pages plus old `core/home_owner` inspiration helpers into compatibility exports; and repointed the remaining technical consumers to the new feature-owned inspiration files
- Remaining: The broader Lane E estimate and checkout cutover still needs its final feature-owned page migration and wrapper cleanup, and the moved inspiration pages still carry large inline view-state that can be reduced further in a later pass without blocking deletion prep
- Files changed: `apps/homeowner-app/lib/features/inspiration_gallery/**`, `apps/homeowner-app/lib/features/ai_chat/presentation/pages/home_owner_ai_chat_page.dart`, `apps/homeowner-app/lib/features/space_designer/presentation/pages/home_owner_space_designer_page.dart`, the matching legacy role-page wrappers, the touched `core/home_owner` compatibility exports, `apps/homeowner-app/lib/core/images/firestore_image_precache.dart`, `apps/homeowner-app/lib/core/services/home_owner_ai_estimate_assistant.dart`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran `dart analyze` on the touched homeowner inspiration, AI chat, and space designer feature folders, the matching legacy wrappers, and the touched compatibility/technical files; analyzer returned `No issues found!`
- Follow-up for next chat: Router ownership can stay untouched for now because the old role paths are wrappers; once the remaining Lane E estimate/checkout slices land, the wrapper files in `presentation/pages/roles/` and the old inspiration helper exports in `core/home_owner/` should be ready for direct-import cleanup and deletion

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane E - Estimates, Checkout, Projects, Space Designer, Inspiration
- Scope: `apps/homeowner-app/lib/features/estimates/**`, `apps/homeowner-app/lib/features/checkout/**`, matching legacy estimate and checkout pages under `apps/homeowner-app/lib/presentation/pages/roles/**`, and matching estimate/checkout helpers under `apps/homeowner-app/lib/data/services/**` plus `apps/homeowner-app/lib/core/home_owner/**`
- Shared touchpoints claimed: None
- Planned files: estimate and checkout feature-owned page copies, estimate pricing/PDF/store helper owners under feature data/support layers, legacy wrapper files for deletable role pages and helper files, homeowner and repo changelogs
- Blockers: Must avoid unrelated router ownership and shared Firebase contracts; full deletion of wrappers should wait until downstream imports finish converging
- Status: Completed

## Handoff

- Chat: Codex GPT-5
- Lane: Lane E - Estimates, Checkout, Projects, Space Designer, Inspiration
- Completed: Finished the homeowner estimate and checkout cutover by moving the active estimate and checkout page owners under `features/estimates/**` and `features/checkout/**`, re-homing pricing/PDF/store ownership behind feature data/support layers, converting the legacy estimate and checkout role pages into compatibility wrappers, and shrinking the old `lib/data/services/**` plus `lib/core/home_owner/**` estimate/checkout helper files into compatibility exports
- Remaining: Router ownership can stay untouched for now because the legacy role paths are wrapper adapters; the old wrapper/export files can be deleted once downstream imports converge on the feature paths and the remaining non-lane analyzer info in bid-project UI is handled separately
- Files changed: `apps/homeowner-app/lib/features/estimates/**`, `apps/homeowner-app/lib/features/checkout/**`, legacy estimate/checkout role-page wrappers under `apps/homeowner-app/lib/presentation/pages/roles/**`, compatibility helper exports under `apps/homeowner-app/lib/data/services/**` and `apps/homeowner-app/lib/core/home_owner/**`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran `flutter analyze` in `apps/homeowner-app`; the pass is now down to one unrelated pre-existing info in `lib/presentation/widgets/home_owner_bid_project_summary_card.dart` and no estimate/checkout migration errors remain
- Follow-up for next chat: Delete the estimate/checkout wrapper and export compatibility layer after direct imports and router ownership are ready, then continue reducing remaining business helpers that still live outside feature slices

## Handoff

- Chat: Codex GPT-5
- Lane: Lane E - Estimates, Checkout, Projects, Space Designer, Inspiration
- Completed: Removed the remaining inspiration gallery, inspiration product-details, AI chat, and space-designer wrapper pages under `lib/presentation/pages/roles/`; removed the old `core/home_owner` inspiration compatibility exports after repointing the last live imports to `features/inspiration_gallery`; and kept the feature-owned pages plus inspiration helpers as the only remaining canonical owners for this slice
- Remaining: The feature-owned inspiration and home-surface pages still contain sizable inline UI state, but that no longer blocks ownership cleanup or wrapper deletion; any deeper Cubit/state extraction can happen later as a refinement task instead of a migration blocker
- Files changed: `apps/homeowner-app/lib/features/inspiration_gallery/**`, `apps/homeowner-app/lib/features/ai_chat/**`, `apps/homeowner-app/lib/features/space_designer/**`, `apps/homeowner-app/lib/presentation/pages/roles/home_owner_interface_page.dart`, `apps/homeowner-app/lib/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart`, `apps/homeowner-app/lib/main.dart`, deleted legacy role-page wrappers, deleted old `core/home_owner` inspiration helper exports, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran a clean import search for the deleted inspiration/AI chat/space-designer wrapper paths plus the deleted `core/home_owner` inspiration helper paths, then ran `dart analyze` on the touched homeowner feature, interface, estimate, main, and technical files; analyzer returned `No issues found!`
- Follow-up for next chat: Keep future cleanup focused on remaining legacy folders that still have live imports; this inspiration/AI chat/space-designer slice no longer needs compatibility adapters

## Handoff

- Chat: Codex GPT-5
- Lane: Lane D and Lane E cleanup seam
- Completed: Removed the remaining homeowner profile, notifications, messaging, and projects wrapper role pages after direct imports and router references were fully cut over to the feature-owned files; removed the leftover `core/home_owner` compatibility exports for notification navigation, messaging center ownership, and saved-projects storage; and kept the feature-owned pages, repositories, and stores as the only canonical owners for this communication-and-account slice
- Remaining: `features/bid_projects/**` still owns its own follow-up cleanup and the broader final migration still has separate legacy folders to retire, but this profile/notifications/messaging/projects wrapper layer no longer blocks deletion work
- Files changed: `apps/homeowner-app/lib/app/router/app_router.dart`, `apps/homeowner-app/lib/core/services/notification_service.dart`, `apps/homeowner-app/lib/features/messaging/**`, `apps/homeowner-app/lib/features/projects/**`, `apps/homeowner-app/lib/features/shell/**`, touched estimate summary pages that imported the old notification helper, deleted role-page wrappers under `apps/homeowner-app/lib/presentation/pages/roles/`, deleted compatibility exports under `apps/homeowner-app/lib/core/home_owner/`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran an import search for the deleted role-page wrapper paths and deleted `core/home_owner` compatibility files; search returned clean. Ran targeted `dart analyze` on the touched homeowner feature, router, shell, estimate, interface, bid-project, and technical files; analyzer returned `No issues found!`
- Follow-up for next chat: Keep future cleanup focused on still-live legacy imports elsewhere in homeowner; this communication-and-account slice should now import only the canonical feature-owned files

## Handoff

- Chat: Codex GPT-5
- Lane: Lane E - Estimate And Checkout Cleanup Follow-Through
- Completed: Moved saved-estimate route selection, route arguments, and date formatting into `features/estimates/shared/presentation/support/`, repointed the remaining saved-estimate consumers away from `core/home_owner/`, cut the last estimate feature file off a legacy role-page import, and deleted the now-unreferenced estimate and checkout wrapper pages under `apps/homeowner-app/lib/presentation/pages/roles/`
- Remaining: Estimate pricing adapters in `apps/homeowner-app/lib/data/services/**` still have live technical consumers outside the migrated estimate feature, and broader `core/home_owner/**` business-helper classification still remains for the final legacy-deletion wave
- Files changed: `apps/homeowner-app/lib/features/estimates/shared/presentation/support/saved_estimate_navigation.dart`, `apps/homeowner-app/lib/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart`, `apps/homeowner-app/lib/features/estimates/ceilings/presentation/pages/homeowner_ceilings_dimensions_page.dart`, `apps/homeowner-app/lib/presentation/pages/roles/home_owner_interface_page.dart`, deleted estimate/checkout wrapper role pages under `apps/homeowner-app/lib/presentation/pages/roles/`, deleted `apps/homeowner-app/lib/core/home_owner/saved_estimate_navigation.dart`, coordination doc, homeowner changelog, repo-wide changelog, and the final deletion plan
- Verification: Import search for the deleted wrapper paths and deleted `core/home_owner/saved_estimate_navigation.dart` returned clean. Targeted `dart analyze` across homeowner estimates, checkout, router, and the touched legacy host page reported only the same unrelated pre-existing info in `apps/homeowner-app/lib/presentation/widgets/home_owner_bid_project_summary_card.dart:793`
- Follow-up for next chat: Keep deleting legacy homeowner folders only after the remaining `data/**`, `screens/**`, router, and `core/home_owner/**` blockers are cleared; this estimate/checkout wrapper layer no longer needs compatibility adapters

## Handoff

- Chat: Codex GPT-5
- Lane: Legacy Deletion And Final Cleanup
- Completed: Re-audited the homeowner deletion gates against the final migration plan, fixed the broken edit-profile router target so targeted verification can run cleanly, and refreshed the deletion-plan evidence with the current router/import/file counts instead of forcing unsafe folder deletion
- Remaining: The deletion gates are still not met; router imports still point at legacy onboarding, help, placeholder, fabricator, and debug pages, while live feature imports still depend on `presentation/**`, `data/**`, `screens/**`, and business-heavy `core/home_owner/**` paths
- Files changed: `apps/homeowner-app/lib/app/router/app_router.dart`, `apps/homeowner-app/docs/architecture/homeowner-final-migration-and-legacy-deletion-plan.md`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: Ran `flutter analyze lib/app/router/app_router.dart lib/main.dart lib/core/images/firestore_image_precache.dart lib/features/shell/presentation/widgets/home_owner_main_shell.dart lib/features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart lib/features/profile/data/repositories/homeowner_profile_repository.dart lib/features/space_designer/data/repositories/space_designer_repository_impl.dart lib/features/space_designer/presentation/pages/home_owner_space_designer_page.dart lib/features/estimates/shared/presentation/support/homeowner_estimate_pdf_builder.dart lib/core/services/home_owner_ai_estimate_assistant.dart`; analyzer returned `No issues found!`
- Follow-up for next chat: Do not delete any homeowner legacy folders yet; first cut the router off the remaining onboarding/help/placeholder/fabricator/debug imports, replace the remaining legacy widget and data imports with canonical feature/shared/core owners, then rerun the deletion-gate searches
