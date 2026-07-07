# Homeowner Migration Coordination Guide

This file exists so five chats can finish the homeowner migration without colliding.

Read this file before making any homeowner migration change.

## Source Of Truth Inputs

- Master plan: [homeowner-clean-architecture-migration-plan.md](./homeowner-clean-architecture-migration-plan.md)
- Migration checklist: [homeowner-clean-architecture-migration-checklist.md](./homeowner-clean-architecture-migration-checklist.md)
- Final deletion plan: [homeowner-final-migration-and-legacy-deletion-plan.md](./homeowner-final-migration-and-legacy-deletion-plan.md)
- Target standard: [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md)
- Repo Flutter rules: [flutter-architecture-rules.md](../../../../agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md)

## Current Final-Wave Snapshot

Measured on `2026-07-06`:

- `lib/presentation/`: 12 files
- `lib/data/`: 4 files
- `lib/core/auth/`: 10 files
- `lib/core/home_owner/`: 22 files
- live `presentation` importing files: 42
- live `data` importing files: 4
- live `screens` importing files: 1
- legacy router imports in `app_router.dart`: 7

## Non-Negotiable Coordination Rules

- Each chat must claim exactly one lane.
- Each chat must edit only its lane files plus explicitly claimed shared touchpoints.
- If a lane needs a file outside its scope, it must record a blocker or handoff here instead of freelancing into another lane.
- No chat may add new business logic to `lib/presentation/`, `lib/data/`, or `lib/screens/`.
- No chat may touch shared Firebase rules, indexes, storage policy, or backend contracts unless separately approved at repo root.
- Chat 5 may not delete legacy folders until Chats 1 to 4 have cleared their success gates.

## Shared Touchpoints

These are high-collision files. Only one active lane may claim each at a time:

- `apps/homeowner-app/lib/main.dart`
- `apps/homeowner-app/lib/app/router/app_router.dart`
- `apps/homeowner-app/lib/features/shell/presentation/widgets/home_owner_main_shell.dart`
- `apps/homeowner-app/lib/presentation/pages/roles/home_owner_interface_page.dart`
- `apps/homeowner-app/lib/presentation/widgets/home_owner_mint_sheet_layout.dart`
- `apps/homeowner-app/lib/presentation/widgets/home_owner_bottom_nav.dart`

## Final Five Lanes

### Lane 1 - Router And Startup

Allowed:

- `apps/homeowner-app/lib/app/router/**`
- feature-owned replacements for onboarding/help/placeholder/fabricator route targets
- `apps/homeowner-app/lib/main.dart` only if claimed
- matching legacy page files only for wrapper reduction or deletion after cutover

Success gate:

- router has zero imports from `presentation/pages/**` and `screens/**`

### Lane 2 - Shell And Home Surface

Allowed:

- `apps/homeowner-app/lib/features/shell/**`
- `apps/homeowner-app/lib/presentation/pages/roles/home_owner_interface_page.dart`
- shell-facing helpers in `apps/homeowner-app/lib/core/home_owner/**`

Success gate:

- shell canonical ownership no longer depends on legacy home-interface ownership

### Lane 3 - Presentation Widget Cleanup

Allowed:

- remaining legacy widget files under `apps/homeowner-app/lib/presentation/widgets/**`
- final destinations under `apps/homeowner-app/lib/shared/**`
- feature-local widget destinations under `apps/homeowner-app/lib/features/**`
- consumer pages that still import those widgets

Success gate:

- zero live imports from `package:app/presentation/`

### Lane 4 - Data And Core Classification

Allowed:

- `apps/homeowner-app/lib/data/**`
- `apps/homeowner-app/lib/core/auth/**`
- `apps/homeowner-app/lib/core/home_owner/**`
- canonical destination files under `features/**`, `shared/**`, or technical `core/**`

Success gates:

- zero live imports from `package:app/data/`
- `core/auth` and `core/home_owner` no longer own feature business logic

### Lane 5 - Final Delete And Verify

Allowed:

- final deletion across `presentation`, `data`, and leftover legacy/core surfaces
- final documentation and completion evidence

Success gate:

- migration reaches full completion and legacy folders are gone

## Start Template

Copy this block before starting work:

```md
## Active Claim

- Chat:
- Lane:
- Scope:
- Shared touchpoints claimed:
- Planned files:
- Blockers:
- Status: In progress
```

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
- Success gate status:
- Follow-up for next chat:
```

## Required Execution Order

1. Lane 1
2. Lane 2
3. Lane 3
4. Lane 4
5. Lane 5

Lanes 2, 3, and 4 may run in parallel only if their claimed files do not overlap.

## Stop Conditions

Stop and update this file before continuing if:

- two chats need the same shared touchpoint
- a lane is about to edit another lane's scope
- a router change would invalidate another lane's in-flight imports
- a core/data move changes the ownership another lane depends on
- a chat is about to delete a legacy file that still has live imports

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane A - Core Boundary Cleanup
- Scope: `apps/homeowner-app/lib/core/images/firestore_image_precache.dart`, `apps/homeowner-app/lib/core/storage/local_storage_service.dart`, `apps/homeowner-app/lib/core/services/notification_service.dart`, and `apps/homeowner-app/lib/core/services/home_owner_ai_estimate_assistant.dart`
- Shared touchpoints claimed: `apps/homeowner-app/lib/shared/**` or `apps/homeowner-app/lib/app/**` only if needed to remove `core/** -> features/**` imports without recreating legacy ownership
- Planned files: the four scoped core files, any minimal new `shared/**` or `app/**` owners required by the cleanup, coordination doc, homeowner changelog, repo-wide changelog
- Blockers: Must avoid unrelated feature rewrites, must not reopen legacy folder ownership, and must document any new shared owner before broadening scope further
- Status: Completed

## Active Claim

- Chat: Chat 2 / Codex GPT-5
- Lane: Lane B - Shared/App Rehoming Support
- Scope: new neutral destination owners under `apps/homeowner-app/lib/shared/**` and `apps/homeowner-app/lib/app/**` that Lane A can import to remove `core/** -> features/**` leakage without editing Lane A's four claimed `core/**` files from this lane
- Shared touchpoints claimed: `apps/homeowner-app/lib/app/notifications/homeowner_notification_navigation.dart`, `apps/homeowner-app/lib/app/startup/homeowner_messaging_bootstrap.dart`, `apps/homeowner-app/lib/shared/data/inspiration/**`, and `apps/homeowner-app/lib/shared/pricing/material_pricing_document.dart`
- Planned files: the new app/shared owner files above, coordination doc, homeowner changelog, repo-wide changelog
- Blockers: Must not edit Lane A's claimed `core/**` files, must keep `shared/**` free of `features/**` imports, and must avoid feature-internal rewrites beyond minimal owner extraction support
- Status: In progress

## Handoff

- Chat: Codex GPT-5
- Lane: Lane 1 - Router And Startup
- Completed: cut `app_router.dart` over from the remaining legacy onboarding, help, browse-placeholder, fabricator, and debug import paths to canonical feature-owned or app-owned route targets; aligned the router with the feature-owned saved-tab navigation import that the cutover exposed during verification
- Remaining: Lane 2 still needs to finish shell/home-surface ownership, and Lane 3 plus Lane 4 still need to drive the remaining legacy `presentation/**` and `data/**` imports to zero before final deletion can begin
- Files changed: `apps/homeowner-app/lib/app/router/app_router.dart`, `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`, homeowner changelog, repo-wide changelog
- Verification: `rg "package:app/presentation/pages/|package:app/screens/" apps/homeowner-app/lib/app/router/app_router.dart` returned clean; `dart analyze apps/homeowner-app/lib/app/router/app_router.dart apps/homeowner-app/lib/app/debug/test_watermark_screen.dart apps/homeowner-app/lib/features/onboarding/presentation/pages/splash_page.dart apps/homeowner-app/lib/features/onboarding/presentation/pages/onboarding_page_two.dart apps/homeowner-app/lib/features/onboarding/presentation/pages/onboarding_page_three.dart apps/homeowner-app/lib/features/shell/presentation/pages/home_owner_help_page.dart apps/homeowner-app/lib/features/shell/presentation/pages/home_owner_home_browse_placeholder_page.dart apps/homeowner-app/lib/features/shell/presentation/pages/fabricator_interface_page.dart apps/homeowner-app/lib/features/shell/presentation/navigation/home_owner_saved_tab.dart apps/homeowner-app/lib/shared/widgets/home_owner_mint_sheet_layout.dart` returned `No issues found!`
- Success gate status: Passed
- Follow-up for next chat: keep router ownership untouched unless a later lane truly needs a new canonical route target; the remaining cleanup should now focus on shell/home ownership and live legacy widget/data imports

## Handoff

- Chat: Codex GPT-5
- Lane: Lane 3 - Presentation Widget Cleanup
- Completed: replaced every remaining live `package:app/presentation/widgets/**` consumer import with canonical `shared/**`, `features/shell/**`, `features/bid_projects/**`, `features/projects/**`, `features/estimates/shared/**`, or `features/auth/**` paths; moved the live phone-verification dialog owner into `features/auth`; repointed stale shell/home imports to their canonical feature-owned widgets; and deleted the now-dead legacy widget wrapper files under `lib/presentation/widgets/`
- Remaining: Lane 4 still needs to finish the broader `data/**` and `core/home_owner/**` classification cleanup, but the legacy widget-import lane itself no longer depends on `presentation/widgets/**`
- Files changed: `apps/homeowner-app/lib/shared/**`, `apps/homeowner-app/lib/features/**` widget consumers in shell, estimates, bid-projects, projects, checkout, inspiration, messaging, notifications, space designer, and auth, plus deleted files under `apps/homeowner-app/lib/presentation/widgets/**`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `rg "package:app/presentation/" apps/homeowner-app/lib` returned zero; ran a targeted `dart analyze` pass across the touched shared/widget owners plus the feature pages that consume them, and analyzer returned `No issues found!`
- Success gate status: Passed
- Follow-up for next chat: keep the remaining cleanup focused on `data/**` and `core/home_owner/**` ownership because the legacy widget import layer is now gone

## Handoff

- Chat: Codex GPT-5
- Lane: Lane 2 - Shell And Home Surface
- Completed: moved the homeowner home-surface owner out of the legacy role page into `features/shell/presentation/pages/home_owner_home_page.dart`; cut `HomeOwnerMainShell` over to canonical shell/feature/shared imports only; repointed shell-owned help, browse-placeholder, floating-cart, bottom-nav, and saved-tab consumers away from legacy `presentation/widgets/**` and `core/home_owner` compatibility imports; and left tiny `core/home_owner` export shims only for downstream lanes that still rely on the saved-tab or home-reselect helpers
- Remaining: Lane 3 still needs to eliminate the remaining live legacy `presentation/**` imports outside the shell-owned slice, and Lane 4 still needs to classify the rest of the business-facing `core/home_owner/**` plus `data/**` surfaces
- Files changed: `apps/homeowner-app/lib/features/shell/**`, `apps/homeowner-app/lib/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart`, `apps/homeowner-app/lib/core/home_owner/home_owner_saved_tab.dart`, `apps/homeowner-app/lib/core/home_owner/home_tab_reselect_scroll.dart`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `rg -n "package:app/presentation/|package:app/data/|package:app/screens/" apps/homeowner-app/lib/features/shell apps/homeowner-app/lib/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart apps/homeowner-app/lib/core/home_owner/home_owner_saved_tab.dart apps/homeowner-app/lib/core/home_owner/home_tab_reselect_scroll.dart` returned clean; `dart analyze lib/features/shell lib/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart lib/core/home_owner/home_owner_saved_tab.dart lib/core/home_owner/home_tab_reselect_scroll.dart` returned `No issues found!`
- Success gate status: Passed
- Follow-up for next chat: keep the shell feature on direct `features/**`, `shared/**`, and technical `core/**` imports only; the remaining legacy widget and data cleanup can now happen without shell/home-surface ownership blocking it

## Handoff

- Chat: Codex GPT-5
- Lane: Lane 4 - Legacy Data And Core Classification
- Completed: removed all live `package:app/data/` imports, re-homed the remaining auth and homeowner business helpers into `features/**` or `shared/**`, rewired imports to the new canonical owners, and deleted `lib/data/`, `lib/core/auth/`, and `lib/core/home_owner/`
- Remaining: final homeowner cleanup is now limited to deleting the last four legacy `lib/presentation/**` files that still remain on disk even though the legacy import and router gates are already clean
- Files changed: `apps/homeowner-app/lib/features/auth/data/support/**`, `apps/homeowner-app/lib/features/bid_projects/data/services/marketplace_bid_service.dart`, `apps/homeowner-app/lib/features/checkout/data/stores/architecture_layout_unlock_store.dart`, `apps/homeowner-app/lib/features/estimates/**`, `apps/homeowner-app/lib/features/inspiration_gallery/domain/entities/architecture_gallery_slide.dart`, `apps/homeowner-app/lib/features/messaging/data/support/**`, `apps/homeowner-app/lib/shared/**`, `apps/homeowner-app/lib/core/services/firebase_initializer.dart`, deleted `apps/homeowner-app/lib/data/**`, deleted `apps/homeowner-app/lib/core/auth/**`, deleted `apps/homeowner-app/lib/core/home_owner/**`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `rg "package:app/data/" apps/homeowner-app/lib`, `rg "package:app/core/auth/" apps/homeowner-app/lib`, and `rg "package:app/core/home_owner/" apps/homeowner-app/lib` all returned zero; `dart analyze apps/homeowner-app/lib` returned `No issues found!`
- Success gate status: Passed
- Follow-up for next chat: run the final deletion lane against the remaining legacy `presentation/**` files and then do one last full homeowner verification sweep

## Handoff

- Chat: Codex GPT-5
- Lane: Lane 5 - Final Delete, Verification, And Completion Audit
- Completed: verified the remaining deletion gates, removed the last live legacy `presentation/**`, `data/**`, `screens/**`, `core/auth/**`, and `core/home_owner/**` ownership, deleted the legacy homeowner folders, updated stale tests to canonical imports, and converted the old final-deletion blocker plan into a completed migration audit
- Remaining: None for the homeowner legacy-folder migration; follow-up work can now happen only inside canonical `app/**`, `features/**`, `shared/**`, and technical `core/**` owners
- Files changed: homeowner router/import consumers across `app/**`, `features/**`, `shared/**`, `main.dart`, deleted legacy homeowner folders, final migration audit doc, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `rg` searches for `package:app/presentation/`, `package:app/data/`, `package:app/screens/`, `package:app/core/home_owner/`, and `package:app/core/auth/` returned clean across homeowner `lib/` and `test/`; `flutter analyze` returned `No issues found!`; `flutter test test/data/services/marketplace_bid_service_category_test.dart` and `flutter test test/widget_test.dart` both passed
- Success gate status: Passed
- Follow-up for next chat: treat the homeowner migration as complete and keep future changes inside the canonical owners only

## Handoff

- Chat: Codex GPT-5
- Lane: Lane A - Core Boundary Cleanup Planning Refresh
- Completed: re-checked the homeowner app against `ARCHITECTURE.md`, confirmed `flutter analyze` is still clean, and corrected the migration docs so they no longer overstate completion beyond the still-open `core/** -> features/**` boundary violations
- Remaining: execute the actual core-boundary cleanup so `rg "package:app/features/" apps/homeowner-app/lib/core` returns zero
- Files changed: `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-plan.md`, `apps/homeowner-app/docs/architecture/homeowner-final-migration-and-legacy-deletion-plan.md`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `flutter analyze` returned `No issues found!`; `rg "package:app/features/" apps/homeowner-app/lib/core` still returned matches in `core/storage/local_storage_service.dart`, `core/images/firestore_image_precache.dart`, `core/services/notification_service.dart`, and `core/services/home_owner_ai_estimate_assistant.dart`
- Success gate status: Not yet passed
- Follow-up for next chat: run the new `Lane A - Core Boundary Cleanup` prompt from the migration plan and do not mark the migration fully architecture-complete until the core import gate is zero

## Handoff

- Chat: Codex GPT-5
- Lane: Lane A - Core Boundary Cleanup
- Completed: removed all homeowner `core/** -> features/**` imports by moving auth-intent ownership to `shared/models`, moving signed-in inspiration image warmup into the inspiration feature, inverting notification routing/bootstrap through runtime hooks configured from startup, and re-homing the AI chat client plus estimate assistant under `features/ai_chat/data/services/`
- Remaining: Lane A itself is complete; any next step is broader migration follow-through outside this lane rather than remaining `core/**` cleanup
- Files changed: `apps/homeowner-app/lib/core/images/firestore_image_precache.dart`, `apps/homeowner-app/lib/core/storage/local_storage_service.dart`, `apps/homeowner-app/lib/core/services/notification_service.dart`, `apps/homeowner-app/lib/shared/models/homeowner_auth_access.dart`, `apps/homeowner-app/lib/features/auth/application/models/homeowner_auth_access.dart`, `apps/homeowner-app/lib/features/inspiration_gallery/data/support/inspiration_gallery_image_warmup.dart`, `apps/homeowner-app/lib/features/ai_chat/data/services/home_owner_ai_chat_client.dart`, `apps/homeowner-app/lib/features/ai_chat/data/services/home_owner_ai_estimate_assistant.dart`, `apps/homeowner-app/lib/main.dart`, the related auth/ai-chat/live-chat/estimate page imports, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `rg "package:app/features/" apps/homeowner-app/lib/core` returned zero; `flutter analyze` in `apps/homeowner-app` returned `No issues found!`
- Success gate status: Passed
- Follow-up for next chat: treat the homeowner `core/**` import gate as green and keep future behavior in `app/**`, `features/**`, or `shared/**` so `core/**` stays technical-only

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane E - Final Verification And Merge Audit
- Scope: coordination doc, migration docs, changelogs, and final verification only after implementation lanes complete
- Shared touchpoints claimed: coordination doc only
- Planned files: `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`, homeowner changelog, repo-wide changelog; migration docs only if final verification status changes
- Blockers: Lane A core-boundary cleanup is still red, so final `rg "package:app/features/" apps/homeowner-app/lib/core` and `flutter analyze` success gates must not be marked complete yet
- Status: Blocked pending implementation lanes

## Handoff

- Chat: Codex GPT-5
- Lane: Lane E - Final Verification And Merge Audit
- Completed: read the required rule stack and coordination state, claimed the final audit lane, checked the lane handoff record for overlap and gate status, and confirmed final verification cannot be marked complete yet
- Remaining: wait for implementation lanes to hand off cleanly, especially Lane A core-boundary cleanup; then run the final `core -> features` boundary search and `flutter analyze`
- Files changed: `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`, homeowner changelog, repo-wide changelog
- Verification: final verification was intentionally not run as a completion gate because Lane A is still marked `Not yet passed`; existing coordination evidence shows the blocker is `core/** -> features/**` imports in `local_storage_service.dart`, `firestore_image_precache.dart`, `notification_service.dart`, and `home_owner_ai_estimate_assistant.dart`
- Success gate status: Blocked
- Follow-up for next chat: finish Lane A before asking Lane E to run final verification; do not mark the homeowner migration architecture-complete until `rg "package:app/features/" apps/homeowner-app/lib/core` returns zero and `flutter analyze` returns `No issues found!`

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane D - AI Chat And Estimate Assistant Ownership
- Scope: `apps/homeowner-app/lib/features/ai_chat/**`, AI estimate-assistant feature ownership, and minimal supporting estimate/inspiration feature imports needed to remove assistant business behavior from `core/**`
- Shared touchpoints claimed: `apps/homeowner-app/lib/core/services/home_owner_ai_estimate_assistant.dart` only for removing or replacing the old core-owned assistant surface after feature ownership lands
- Planned files: feature-owned AI assistant files, AI chat repository/use case wiring if needed, coordination doc, homeowner changelog, and repo-wide changelog
- Blockers: Must not alter unrelated router ownership, shared Firebase contracts, or Lane A core files beyond the claimed assistant touchpoint
- Status: In progress

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane C - Messaging And Notification Ownership Follow-Through
- Scope: `apps/homeowner-app/lib/features/messaging/**`, `apps/homeowner-app/lib/features/notifications/**`, and app-level notification routing targets only if needed and coordinated
- Shared touchpoints claimed: None
- Planned files: feature-owned notification payload/support model, messaging center imports, notification navigation/page follow-through, coordination doc, homeowner changelog, repo-wide changelog
- Blockers: Must not edit Lane A claimed core files and must avoid unrelated feature areas
- Status: Completed

## Handoff

- Chat: Codex GPT-5
- Lane: Lane C - Messaging And Notification Ownership Follow-Through
- Completed: extracted the homeowner notification payload/action contract into a canonical notifications feature-owned model, repointed messaging listeners to that payload contract instead of importing the notifications navigation function file, and updated notifications navigation plus notification-page styling to use the same shared feature-owned payload owner
- Remaining: Lane A still owns the actual `core/** -> features/**` cleanup in `notification_service.dart`; this lane only completed the feature-side follow-through needed so that future core cutover no longer depends on cross-feature constants living in the navigation file
- Files changed: `apps/homeowner-app/lib/features/notifications/domain/entities/homeowner_notification_payload.dart`, `apps/homeowner-app/lib/features/notifications/application/homeowner_notification_navigation.dart`, `apps/homeowner-app/lib/features/notifications/presentation/pages/homeowner_notification_page.dart`, `apps/homeowner-app/lib/features/messaging/data/repositories/homeowner_messaging_center.dart`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `flutter analyze lib/features/messaging lib/features/notifications` returned `No issues found!`; `rg -n "features/notifications/application/homeowner_notification_navigation\.dart" apps/homeowner-app/lib/features/messaging` returned zero, confirming messaging no longer depends on the notifications navigation function file for payload constants
- Success gate status: Passed for the feature-side follow-through scope
- Follow-up for next chat: keep future notification payload shape changes in the notifications feature-owned payload model, and let Lane A switch the core notification service onto the final canonical owner without reopening feature-side constant duplication

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane E - Final Verification And Merge Audit
- Scope: coordination doc, migration docs, changelogs, and final verification only after Lanes A-D finish
- Shared touchpoints claimed: coordination doc only
- Planned files: coordination doc, migration docs if status needs correction, homeowner changelog, repo-wide changelog
- Blockers: Lane A is still marked `Not yet passed`, and Lane D is currently in progress on `apps/homeowner-app/lib/core/services/home_owner_ai_estimate_assistant.dart`, which is also one of the Lane A core-boundary blocker files
- Status: Blocked pending implementation handoffs

## Handoff

- Chat: Codex GPT-5
- Lane: Lane E - Final Verification And Merge Audit
- Completed: re-read the required rule stack and current coordination state, re-claimed the final audit lane, reviewed Lanes A-D plus the previous deletion handoffs, and confirmed final verification cannot be run as a completion gate yet
- Remaining: wait for Lane A and the currently active Lane D to hand off cleanly; confirm the `home_owner_ai_estimate_assistant.dart` touchpoint has a single completed owner before final verification
- Files changed: coordination doc, homeowner changelog, repo-wide changelog, migration status docs
- Verification: final completion checks were intentionally not run because implementation lanes are not all green; current blockers are Lane A `core/** -> features/**` cleanup not passed and Lane D in progress on a Lane A blocker touchpoint
- Success gate status: Blocked
- Follow-up for next chat: finish Lane A and Lane D, then ask Lane E to run `rg "package:app/features/" apps/homeowner-app/lib/core` and `flutter analyze`; do not mark the homeowner migration architecture-complete before both checks pass

## Active Claim Update

- Chat: Codex GPT-5
- Lane: Lane D - AI Chat And Estimate Assistant Ownership
- Added shared touchpoint: `apps/homeowner-app/lib/core/services/home_owner_ai_chat_client.dart`
- Reason: the AI chat client currently imports the core-owned estimate assistant, which imports estimates and inspiration feature code; moving the client and assistant together keeps `core/**` technical-only without leaving a core-to-feature compatibility adapter.
- Status: In progress

## Active Claim

- Chat: Codex GPT-5
- Lane: Lane E - Final Verification And Merge Audit
- Scope: coordination doc, migration docs, changelogs, and final verification only after implementation lanes complete
- Shared touchpoints claimed: coordination doc only
- Planned files: coordination doc, migration docs if status needs correction, homeowner changelog, repo-wide changelog
- Blockers: Lane A is still recorded as `Not yet passed`; Lane B, Lane C, and Lane D still have active in-progress claims without completed handoffs; Lane D is still working on `home_owner_ai_estimate_assistant.dart` and `home_owner_ai_chat_client.dart`, which are part of the core-boundary cleanup area
- Status: Blocked pending implementation handoffs

## Handoff

- Chat: Codex GPT-5
- Lane: Lane E - Final Verification And Merge Audit
- Completed: re-read the required rule stack, reviewed the latest coordination state, re-claimed the final audit lane, and confirmed the merge audit cannot run final completion checks yet because active implementation lanes have not handed off cleanly
- Remaining: wait for Lane A, Lane B, Lane C, and Lane D to either pass or record their exact blockers; then run the final `rg "package:app/features/" apps/homeowner-app/lib/core` and `flutter analyze` gates
- Files changed: coordination doc, migration docs, homeowner changelog, repo-wide changelog
- Verification: final completion checks were intentionally not run because implementation lane status is still red/in progress; current blockers are Lane A `Not yet passed`, Lane B `In progress`, Lane C `In progress`, and Lane D `In progress`
- Success gate status: Blocked
- Follow-up for next chat: complete or explicitly block the active implementation lanes before asking Lane E to mark the homeowner migration architecture-complete

## Handoff

- Chat: Codex GPT-5
- Lane: Lane D - AI Chat And Estimate Assistant Ownership
- Completed: moved the homeowner AI chat client and estimate assistant out of `core/services/**` into the feature-owned AI chat data service layer, updated the AI chat repository/page and live-support chat page to use the new feature-owned client, and removed the core-owned assistant surface that imported estimates and inspiration feature code
- Remaining: no Lane D implementation blocker remains; the broader core-boundary gate still has unrelated `notification_service.dart` feature imports for Lane A/Lane C coordination
- Canonical import for Lane A: replace any stale `package:app/core/services/home_owner_ai_chat_client.dart` import with `package:app/features/ai_chat/data/services/home_owner_ai_chat_client.dart`
- Canonical import for Lane A: replace any stale `package:app/core/services/home_owner_ai_estimate_assistant.dart` import with `package:app/features/ai_chat/data/services/home_owner_ai_estimate_assistant.dart`
- Files changed: `apps/homeowner-app/lib/features/ai_chat/data/services/**`, AI chat repository/page consumers, `apps/homeowner-app/lib/features/messaging/presentation/pages/homeowner_live_chat_page.dart`, coordination doc, homeowner changelog, and repo-wide changelog
- Verification: `flutter analyze lib/features/ai_chat lib/features/messaging/presentation/pages/homeowner_live_chat_page.dart` returned `No issues found!`; targeted `dart analyze` on the moved services and direct consumers returned `No issues found!`; `rg -n "package:app/core/services/home_owner_ai_(chat_client|estimate_assistant)|home_owner_ai_(chat_client|estimate_assistant)" apps/homeowner-app/lib apps/homeowner-app/test` found only the new feature-owned paths
- Success gate status: Passed for Lane D
- Follow-up for next chat: Lane A can remove `home_owner_ai_estimate_assistant.dart` from its blocker list; the remaining `core/** -> features/**` hits are outside the AI chat assistant ownership lane
