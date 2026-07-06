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

As of the `2026-07-06` cleanup audit, the deletion gates are still blocked by live code dependencies, not just by leftover files on disk.

- 71 files still remain in `lib/presentation/`
- 7 files still remain in `lib/data/`
- 10 files still remain in `lib/core/auth/`
- 30 files still remain in `lib/core/home_owner/`
- 1 file still remains in `lib/screens/`
- `rg "package:app/presentation/" apps/homeowner-app/lib` still returns 157 live imports
- `rg "package:app/data/" apps/homeowner-app/lib` still returns 33 live imports
- `rg "package:app/screens/" apps/homeowner-app/lib` still returns 1 live import
- `apps/homeowner-app/lib/app/router/app_router.dart` still carries 45 legacy imports to `presentation/pages/**` or `screens/**`

## Deletion Gate Status On 2026-07-06

The gates for final legacy deletion are **not** met yet.

### Gate Failure 1 - Router Still Targets Legacy Presentation

`apps/homeowner-app/lib/app/router/app_router.dart` still imports onboarding, auth, role, and debug screens from:

- `package:app/presentation/pages/onboarding/**`
- `package:app/presentation/pages/auth/**`
- `package:app/presentation/pages/roles/**`
- `package:app/screens/test_watermark_screen.dart`

This means route registration has not been cut over to feature-owned presentation surfaces yet.

### Gate Failure 2 - Feature And Core Code Still Depend On Legacy `presentation/`

Live feature/core imports still point at legacy presentation files, including:

- `features/shell/presentation/widgets/home_owner_main_shell.dart` -> legacy role pages and `presentation/widgets/home_owner_floating_cart_button.dart`
- `features/notifications/presentation/pages/homeowner_notification_page.dart` -> legacy shell widgets
- `features/messaging/presentation/pages/homeowner_chat_threads_page.dart` -> legacy shell widgets
- `features/profile/presentation/pages/homeowner_profile_page.dart` -> legacy shell host adapter
- `features/bid_projects/presentation/pages/**` -> legacy marketplace and shell widgets
- `features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart` -> `presentation/widgets/phone_verification_status_dialog.dart`

This means compatibility adapters and widget cutovers are still active.

### Gate Failure 3 - Feature And Core Code Still Depend On Legacy `data/`

Live feature/core imports still point at legacy data files, including:

- `main.dart` and `core/images/firestore_image_precache.dart` -> `data/services/firebase_initializer.dart`
- `features/auth/**` and `features/profile/**` -> `data/repositories/authentication_repository.dart`
- `features/space_designer/**` -> `data/services/home_owner_category_backend_service.dart`
- `core/home_owner/home_owner_estimate_pdf_builder.dart` and `core/services/home_owner_ai_estimate_assistant.dart` -> legacy pricing services

This means `lib/data/` is still serving live production paths and cannot be deleted.

### Gate Failure 4 - Business Logic Still Lives In `core/auth/` And `core/home_owner/`

The current cleanup audit still found business-owned files under:

- `core/auth/` for homeowner auth flow support and OTP orchestration helpers
- `core/home_owner/` for estimate PDF generation, saved-state stores, notification navigation, inspiration helpers, and other homeowner feature behavior

These files still need classification into feature-owned or technical-only destinations before deletion is safe.

### Gate Failure 5 - Compatibility Adapters Still Exist By Design

The shell migration intentionally left compatibility exports under legacy `presentation/widgets/` so downstream lanes could cut over incrementally.

Until those legacy imports are replaced with canonical `features/**` or `shared/**` imports, removing `lib/presentation/` would break live build paths.

## Final Migration Phases

### Phase 1 - Finish Auth Ownership

- move remaining guest-auth sheet orchestration fully behind feature Cubits and use cases
- move auth support types out of `core/auth/` when they are business-owned
- leave only truly technical session/bootstrap concerns outside the feature if absolutely required

Exit gate:

- `lib/presentation/pages/auth/` is either deleted or reduced to temporary export adapters only
- `core/auth/` no longer owns business flow orchestration

### Phase 2 - Finish Profile, Notifications, Messaging, And Projects

- move remaining role pages into:
  - `features/profile/presentation/pages/`
  - `features/notifications/presentation/pages/`
  - `features/messaging/presentation/pages/`
  - `features/projects/presentation/pages/`
- move store and repository behavior out of `core/home_owner/`

Exit gate:

- those role pages no longer exist under legacy `presentation/pages/roles/`

### Phase 3 - Finish Inspiration, AI Chat, And Space Designer

- move homeowner inspiration pages to `features/inspiration_gallery/presentation/`
- move AI chat page to `features/ai_chat/presentation/`
- move space designer page to `features/space_designer/presentation/`
- move business repositories and helpers out of `core/home_owner/` and `core/services/` when they are feature-owned

Exit gate:

- no inspiration, AI chat, or space designer business logic remains in legacy presentation or `core/home_owner/`

### Phase 4 - Finish Checkout And Estimate Features

- create or complete feature slices for:
  - `estimates/windows`
  - `estimates/main_gate`
  - `estimates/safety_grills`
  - `estimates/aluminum_panels`
  - `estimates/ceilings`
  - `estimates/wardrobe_panels`
  - `estimates/preview`
  - `estimates/saved_estimates`
- move estimate pricing, estimate storage, estimate preview, and estimate PDF responsibilities to feature-owned layers
- move checkout pages and remaining checkout support to `features/checkout/`

Exit gate:

- estimate role pages no longer own the feature logic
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

- Import search confirmed 157 live `presentation` imports, 33 live `data` imports, and 1 live `screens` import under `apps/homeowner-app/lib`
- Route audit confirmed `app_router.dart` still imports 45 legacy route targets from `presentation/pages/**` or `screens/**`
- Targeted analyzer pass across the active blocker files completed successfully:
  `dart analyze lib/app/router/app_router.dart lib/features/shell/presentation/widgets/home_owner_main_shell.dart lib/features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart lib/features/auth/application/use_cases/homeowner_auth_session_use_case.dart lib/features/notifications/presentation/pages/homeowner_notification_page.dart lib/features/messaging/presentation/pages/homeowner_chat_threads_page.dart lib/features/profile/presentation/pages/homeowner_profile_page.dart lib/features/profile/data/repositories/homeowner_profile_repository.dart lib/features/bid_projects/presentation/pages/homeowner_project_bids_page.dart lib/features/bid_projects/presentation/pages/homeowner_bid_vendor_chat_page.dart lib/features/space_designer/data/repositories/space_designer_repository_impl.dart lib/core/home_owner/home_owner_estimate_pdf_builder.dart lib/core/services/home_owner_ai_estimate_assistant.dart lib/core/images/firestore_image_precache.dart lib/main.dart`
- That targeted analyzer run returned `No issues found!`

## Definition Of Done

The homeowner migration is complete only when:

- `lib/presentation/` is gone
- `lib/data/` is gone
- `lib/screens/` is gone
- `core/auth/` no longer owns feature business logic
- `core/home_owner/` no longer owns feature business logic
- feature ownership matches `ARCHITECTURE.md`
- no compatibility wrappers are required
