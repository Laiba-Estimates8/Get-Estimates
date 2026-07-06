# Homeowner Final Migration And Legacy Deletion Plan

Use this document to complete the homeowner migration and then delete the legacy folder structure safely.

This plan follows only [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md) plus the repo Flutter rules.

## Goal

Finish the homeowner app migration so these legacy areas can be deleted:

- `apps/homeowner-app/lib/data/`
- `apps/homeowner-app/lib/presentation/`
- `apps/homeowner-app/lib/screens/`
- business-heavy files in `apps/homeowner-app/lib/core/auth/`
- business-heavy files in `apps/homeowner-app/lib/core/home_owner/`

## Important Rule

Deletion is the last step, not the first step.

No legacy folder may be deleted until every moved feature has:

- feature-owned presentation
- feature-owned data layer
- feature-owned business use cases and repository contracts
- analyzer pass for the touched scope
- router compatibility confirmed

## Final Target Structure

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

## Current Blockers To Deletion

As of the latest `2026-07-06` cleanup audit, the deletion gates are still blocked by live code dependencies, not just by leftover files on disk.

- 67 files still remain in `lib/presentation/`
- 7 files still remain in `lib/data/`
- 10 files still remain in `lib/core/auth/`
- 26 files still remain in `lib/core/home_owner/`
- 1 file still remains in `lib/screens/`
- `rg -l "package:app/presentation/" apps/homeowner-app/lib -g "*.dart"` still returns 46 live importing files
- `rg -l "package:app/data/" apps/homeowner-app/lib -g "*.dart"` still returns 20 live importing files
- `rg -l "package:app/screens/" apps/homeowner-app/lib -g "*.dart"` still returns 1 live importing file
- `apps/homeowner-app/lib/app/router/app_router.dart` still carries 12 legacy imports to `presentation/pages/**` or `screens/**`
- A targeted analyzer pass across the active blocker files succeeds now, but the router and import deletion gates are still not met

## Deletion Gate Status On 2026-07-06

The gates for final legacy deletion are **not** met yet.

### Gate Failure 1 - Router Still Targets Legacy Presentation

`apps/homeowner-app/lib/app/router/app_router.dart` still imports onboarding pages, selected role pages, the fabricator role page, and the debug screen from:

- `package:app/presentation/pages/onboarding/**`
- `package:app/presentation/pages/roles/fabricator_interface_page.dart`
- `package:app/presentation/pages/roles/home_owner_home_browse_placeholder_page.dart`
- `package:app/presentation/pages/roles/home_owner_help_page.dart`
- `package:app/screens/test_watermark_screen.dart`

Auth and edit-profile route targets are already cut over, but route registration has still not been fully cut over to feature-owned presentation surfaces yet.

### Gate Failure 2 - Feature And Core Code Still Depend On Legacy `presentation/`

Live feature/core imports still point at legacy presentation files, including:

- `features/shell/presentation/widgets/home_owner_main_shell.dart` -> legacy home interface page and `presentation/widgets/home_owner_floating_cart_button.dart`
- `features/bid_projects/presentation/pages/**` -> legacy marketplace pricing, summary, and mint-sheet widgets
- `features/projects/presentation/pages/homeowner_projects_page.dart` -> legacy bid summary and mint-sheet widgets
- `features/notifications/presentation/pages/homeowner_notification_page.dart` -> legacy mint-sheet widget
- `features/messaging/presentation/pages/**` -> legacy mint-sheet widget
- `features/checkout/presentation/pages/**` -> legacy mint-sheet widget
- large parts of `features/estimates/**` -> legacy wizard, bottom-nav, CTA, summary, and mint-sheet widgets
- `features/auth/presentation/pages/**` and `features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart` -> `presentation/widgets/phone_verification_status_dialog.dart`

This means compatibility adapters and widget cutovers are still active across several feature slices.

### Gate Failure 3 - Feature And Core Code Still Depend On Legacy `data/`

Live feature/core imports still point at legacy data files, including:

- `main.dart` and `core/images/firestore_image_precache.dart` -> `data/services/firebase_initializer.dart`
- `features/auth/**` and `features/profile/**` -> `data/repositories/authentication_repository.dart`
- `features/space_designer/**` and `features/estimates/ceilings/**` -> `data/services/home_owner_category_backend_service.dart`
- estimate summary surfaces and bid-project widgets -> `data/services/marketplace_bid_service.dart`
- `core/services/home_owner_ai_estimate_assistant.dart` -> legacy pricing service export paths

This means `lib/data/` is still serving live production paths and cannot be deleted.

### Gate Failure 4 - Business Logic Still Lives In `core/auth/` And `core/home_owner/`

The current cleanup audit still found live business ownership or business-facing compatibility surfaces under:

- `core/auth/` for `synthetic_auth_email.dart`, `retired_quick_sign_in_cleanup.dart`, and compatibility entry points that still bridge active auth consumers
- `core/home_owner/` for estimate configuration/options, saved-navigation state, notification navigation, messaging helpers, shell tab helpers, and other homeowner feature behavior that still has 50 live imports across the app

These files still need classification into feature-owned or technical-only destinations before deletion is safe.

### Gate Failure 5 - Compatibility Adapters Still Exist By Design

The shell migration intentionally left compatibility exports under legacy `presentation/widgets/` so downstream lanes could cut over incrementally.

Until those legacy imports are replaced with canonical `features/**` or `shared/**` imports, removing `lib/presentation/` would break live build paths.

## Final Migration Phases

### Phase 1 - Finish Auth Ownership

- Mostly complete already.
- Remaining work:
  - move router targets and live imports off `lib/presentation/pages/auth/**`
  - delete legacy auth pages only after import searches and targeted analyzer checks are clean
  - remove the compatibility adapter in `lib/data/repositories/authentication_repository.dart` when no live caller still depends on it
  - classify the remaining `core/auth/synthetic_auth_email.dart` and `core/auth/retired_quick_sign_in_cleanup.dart` files into final owners or leave them as explicitly temporary leftovers until their downstream lanes finish

Exit gate:

- `lib/presentation/pages/auth/` is either deleted or reduced to temporary export adapters only
- `core/auth/` no longer owns business flow orchestration
- only the explicitly accepted leftover auth utilities remain outside `features/auth`

### Phase 2 - Finish Profile, Notifications, Messaging, And Projects

- Mostly complete already.
- Remaining work:
  - remove the wrapper role pages after router/import cutover
  - continue shrinking any remaining business-owned helpers from `core/home_owner/`

Exit gate:

- those role pages no longer exist under legacy `presentation/pages/roles/`

### Phase 3 - Finish Inspiration, AI Chat, And Space Designer

- Mostly complete already.
- Remaining work:
  - remove the wrapper pages and compatibility exports after live imports converge
  - keep trimming copied legacy page state where it still behaves like legacy presentation

Exit gate:

- no inspiration, AI chat, or space designer business logic remains in legacy presentation or `core/home_owner/`

### Phase 4 - Finish Checkout And Estimate Features

- The feature-owned destinations now exist and much of the cutover work is done.
- Remaining work:
  - keep estimate and checkout ownership inside `features/estimates/**` and `features/checkout/**` now that the legacy role-page wrappers are deleted
  - remove the remaining estimate and checkout dependencies from old `lib/data/services/**` compatibility files
  - finish the broader `core/home_owner/**` business-helper classification that still touches estimate-adjacent support concerns
  - finish classifying estimate PDF and pricing helpers into feature-owned or technical-only destinations

Exit gate:

- estimate and checkout role-page wrappers are gone
- estimate data calls no longer come from `lib/data/services/`

### Phase 5 - Finish Shared And Technical Classification

- review every remaining file in `core/home_owner/`
- move reusable UI to `shared/`
- move feature logic to features
- keep only technical infrastructure in `core/`
- review `data/services/` and classify each file into feature data or technical core

Exit gate:

- `core/` contains technical-only concerns
- `shared/` contains only real shared code

### Phase 6 - Replace Compatibility Adapters

- remove temporary export wrappers
- replace legacy imports with canonical feature/shared imports
- confirm router uses feature-owned presentation surfaces directly

Exit gate:

- no production import path depends on legacy presentation wrappers

### Phase 7 - Delete Legacy Folders

Delete only after all previous phase gates are complete:

- delete `lib/screens/`
- delete `lib/data/`
- delete `lib/presentation/`
- delete empty or now-invalid business-owned files from `core/auth/`
- delete empty or now-invalid business-owned files from `core/home_owner/`

## Deletion Checklist

Before deleting any legacy folder, verify:

- `rg "package:app/presentation/" apps/homeowner-app/lib` returns no live legacy imports
- `rg "package:app/data/" apps/homeowner-app/lib` returns no live legacy imports
- `rg "package:app/screens/" apps/homeowner-app/lib` returns no live legacy imports
- route registration points to feature-owned pages
- moved feature slices pass targeted analyzer runs
- manual smoke verification is complete for touched journeys
- changelogs are updated

## Safe Delete Order

1. delete `lib/screens/`
2. delete leaf legacy widget files that are no longer imported
3. delete legacy role pages after route cutover
4. delete legacy auth pages after auth cutover
5. delete `lib/data/`
6. delete business-owned leftovers from `core/auth/`
7. delete business-owned leftovers from `core/home_owner/`
8. delete `lib/presentation/` only when empty

## High-Signal Remaining Worklist

If a team wants the shortest real path to final deletion, the next tasks should be:

1. Cut `app_router.dart` off legacy auth, onboarding, role, and debug page imports
2. Replace the remaining live `presentation/widgets/**` imports in feature pages with `features/shell/**`, `shared/**`, or feature-local widgets
3. Replace the remaining live `data/**` imports in `main.dart`, auth/profile, space designer, PDF/pricing, and other blocker files
4. Finish the final `core/home_owner/**` business-helper classification
5. Run import-search gates again and only then delete wrappers and folders

## Verification Standard

At minimum, after each migration slice:

- `dart analyze` on the touched homeowner scope
- import search for old paths
- route smoke check
- manual QA for the touched homeowner journey

Before final legacy deletion:

- targeted analyzer pass for every migrated feature lane
- app-wide homeowner analyzer pass if practical
- manual smoke pass across auth, shell, projects, estimates, checkout, profile, messaging, notifications, inspiration, AI chat, and space designer

## Cleanup Audit Evidence On 2026-07-06

- Import search confirmed 105 live `presentation` imports, 23 live `data` imports, and 1 live `screens` import under `apps/homeowner-app/lib`
- Route audit confirmed `app_router.dart` still imports 7 legacy route targets from `presentation/pages/**` or `screens/**`
- Targeted analyzer pass across the current estimate/checkout cleanup seam completed with one unrelated pre-existing info:
  `dart analyze apps/homeowner-app/lib/features/estimates apps/homeowner-app/lib/features/checkout apps/homeowner-app/lib/presentation/pages/roles/home_owner_interface_page.dart apps/homeowner-app/lib/app/router/app_router.dart apps/homeowner-app/lib/presentation/widgets/home_owner_bid_project_summary_card.dart`
- That targeted analyzer run reported only the same unrelated pre-existing info in `apps/homeowner-app/lib/presentation/widgets/home_owner_bid_project_summary_card.dart:793`

## Definition Of Done

The homeowner migration is complete only when:

- `lib/presentation/` is gone
- `lib/data/` is gone
- `lib/screens/` is gone
- `core/auth/` no longer owns feature business logic
- `core/home_owner/` no longer owns feature business logic
- feature ownership matches `ARCHITECTURE.md`
- no compatibility wrappers are required
