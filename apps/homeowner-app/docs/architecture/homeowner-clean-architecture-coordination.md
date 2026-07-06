# Homeowner Migration Coordination Guide

This file exists so five chats can finish the homeowner migration without colliding.

Read this file before making any homeowner migration change.

## Source Of Truth Inputs

- Master plan: [homeowner-clean-architecture-migration-plan.md](./homeowner-clean-architecture-migration-plan.md)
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
- Lane: Lane 2 - Shell And Home Surface
- Scope: `apps/homeowner-app/lib/features/shell/**`, `apps/homeowner-app/lib/presentation/pages/roles/home_owner_interface_page.dart`, and shell-facing helpers in `apps/homeowner-app/lib/core/home_owner/**`
- Shared touchpoints claimed: `apps/homeowner-app/lib/features/shell/presentation/widgets/home_owner_main_shell.dart`, `apps/homeowner-app/lib/presentation/pages/roles/home_owner_interface_page.dart`
- Planned files: shell-owned home surface page/widget destinations, shell helper imports, coordination doc, homeowner changelog, repo-wide changelog
- Blockers: Must avoid router ownership changes and avoid touching bid-project pricing widgets
- Status: Completed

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
