# Homeowner App Clean Architecture Migration Plan

This document is the source of truth for moving `apps/homeowner-app` to the target structure defined in [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md).

## Goal

Finish the homeowner migration all the way to the target clean architecture end state:

- feature-based ownership under `lib/features/`
- technical-only `lib/core/`
- reusable app-wide code under `lib/shared/`
- no active production dependency on legacy `lib/presentation/`, `lib/data/`, or `lib/screens/`

## Real Status On 2026-07-06

The homeowner migration is in the final cleanup phase, not the early migration phase.

Current measured blocker counts:

- `lib/presentation/`: 12 files
- `lib/data/`: 4 files
- `lib/core/auth/`: 10 files
- `lib/core/home_owner/`: 22 files
- `lib/screens/`: 0 files on disk, but 1 legacy `screens` import still exists in the router
- live files importing `package:app/presentation/`: 42
- live files importing `package:app/data/`: 4
- live files importing `package:app/screens/`: 1
- legacy route imports still present in `app_router.dart`: 7

This means:

- the migration is much closer to completion than the earlier docs described
- most feature destinations already exist
- the remaining work is now a controlled final cutover and deletion program
- the app is still not 100 percent complete yet, so deletion must remain gated

## What Is Already Substantially Migrated

These areas should now be treated as cleanup and ownership convergence, not first-pass migration:

- `features/auth`
- `features/shell`
- `features/profile`
- `features/notifications`
- `features/messaging`
- `features/projects`
- `features/bid_projects`
- `features/inspiration_gallery`
- `features/ai_chat`
- `features/space_designer`
- `features/checkout`
- `features/estimates/**`
- `shared/` baseline widgets and presentation helpers

## What Still Blocks 100 Percent Completion

### Blocker 1 - Router Still Imports Legacy Paths

`apps/homeowner-app/lib/app/router/app_router.dart` still imports:

- `presentation/pages/onboarding/splash_page.dart`
- `presentation/pages/onboarding/onboarding_page_two.dart`
- `presentation/pages/onboarding/onboarding_page_three.dart`
- `presentation/pages/roles/fabricator_interface_page.dart`
- `presentation/pages/roles/home_owner_home_browse_placeholder_page.dart`
- `presentation/pages/roles/home_owner_help_page.dart`
- `screens/test_watermark_screen.dart`

### Blocker 2 - Feature Pages Still Import Legacy Presentation Widgets

The remaining `presentation` imports are concentrated in:

- shell/home surface
- bid-project widgets and pages
- projects widgets and pages
- notifications and messaging pages
- checkout pages
- inspiration product-details page
- many estimate pages

### Blocker 3 - A Small Legacy Data Layer Still Has Live Consumers

The remaining `data` imports are concentrated in:

- pricing helpers used by bid-project and project summary widgets
- legacy category backend export path
- technical AI estimate support

### Blocker 4 - Business-Oriented Homeowner Helpers Still Live In `core/home_owner/`

`core/home_owner/` is smaller now, but final classification is still required for:

- home interface ownership
- estimate options and helper assets
- cart and purchased-assets support
- saved/shell navigation support
- remaining business-facing stores and helper utilities

### Blocker 5 - Temporary Compatibility Adapters Still Exist Intentionally

Some legacy files are still acting as safe bridge points. They must be removed only after imports and route ownership are fully cut over.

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
    ├── projects/
    ├── bid_projects/
    ├── checkout/
    ├── inspiration_gallery/
    ├── ai_chat/
    ├── space_designer/
    └── estimates/
        ├── aluminum_panels/
        ├── ceilings/
        ├── main_gate/
        ├── preview/
        ├── safety_grills/
        ├── saved_estimates/
        ├── shared/
        ├── wardrobe_panels/
        └── windows/
```

## Final Migration Principles

- Do not create new business logic in `lib/presentation/`, `lib/data/`, or `lib/screens/`.
- Do not delete legacy files until route and import gates are clean.
- Prefer one owner per file.
- Move import ownership first, then delete adapters.
- Keep `core/` technical only.
- Keep reusable app-wide UI under `shared/`.
- Keep feature-specific UI inside its feature.

## Five-Chat Final Execution Model

Use exactly five chats. Each chat owns one lane only.

### Chat 1 - Router And Startup Lane

Owns:

- `apps/homeowner-app/lib/app/router/**`
- new feature-owned onboarding, help, placeholder, and fabricator route targets
- `apps/homeowner-app/lib/main.dart` only if needed for route/startup cleanup

Must finish:

- cut router imports off legacy onboarding, help, placeholder, fabricator, and debug paths
- create canonical feature-owned page locations where missing
- reduce or delete the last legacy route-owner pages only after the router is clean

Must not edit:

- bid-project pricing widgets
- estimate widget cleanup
- auth internals beyond stable feature-owned entry points

### Chat 2 - Shell And Home Surface Lane

Owns:

- `apps/homeowner-app/lib/features/shell/**`
- home surface ownership now still living under legacy `presentation/pages/roles/home_owner_interface_page.dart`
- shell-specific legacy widgets and helpers

Must finish:

- move home-surface ownership behind feature-owned shell pages/widgets
- cut `HomeOwnerMainShell` off legacy home interface and floating-cart dependencies
- classify shell-only helpers out of `core/home_owner/` where practical

Must not edit:

- bid-project pricing
- estimate feature pages outside shell ownership
- shared router ownership except through agreed handoff

### Chat 3 - Shared Widget And Legacy Presentation Import Lane

Owns:

- remaining reusable legacy widgets under `apps/homeowner-app/lib/presentation/widgets/**`
- new canonical destinations under `apps/homeowner-app/lib/shared/**`
- feature-local widget moves when a widget is not truly shared

Must finish:

- drive the remaining 42 live `presentation` imports toward `shared/**`, `features/**`, or `features/shell/**`
- remove summary, mint-sheet, wizard, bottom-nav, CTA, gallery, and preview adapters from the remaining feature pages
- leave only wrappers that are still genuinely needed by other active lanes

Must not edit:

- router startup ownership
- auth business logic
- backend service contracts

### Chat 4 - Data And Core Classification Lane

Owns:

- remaining `apps/homeowner-app/lib/data/**`
- remaining business-owned files under `apps/homeowner-app/lib/core/auth/**`
- remaining business-owned files under `apps/homeowner-app/lib/core/home_owner/**`
- feature-owned replacements under `features/**` or technical replacements under `core/**`

Must finish:

- remove the last 4 live `data` imports
- classify remaining `core/auth` and `core/home_owner` files into feature-owned, shared, or technical-only homes
- leave behind only technical files that truly belong in `core/`

Must not edit:

- startup/router page ownership except stable import updates
- unrelated UI cleanup unless required for a moved core/data owner

### Chat 5 - Final Deletion And Verification Lane

Owns:

- final cleanup across `lib/presentation/`, `lib/data/`, `lib/screens/`, `core/auth/`, and `core/home_owner/`
- final doc status and deletion evidence

Must finish:

- verify Chats 1 to 4 have cleared their gates
- delete legacy folders and wrappers in safe order
- run final import searches and analyzer checks
- update docs to reflect true completion state

Must not start deletion until:

- router legacy imports are zero
- live `presentation` imports are zero
- live `data` imports are zero
- live `screens` imports are zero

## Required Chat Sequence

Use this execution order:

1. Chat 1
2. Chat 2
3. Chat 3
4. Chat 4
5. Chat 5

Chats 2, 3, and 4 may run in parallel only if they follow the coordination file exactly and do not claim the same touchpoint files.

## Definition Of Done

The homeowner migration is 100 percent complete only when all of these are true:

- `lib/presentation/` is deleted
- `lib/data/` is deleted
- `lib/screens/` has no live import and no remaining purpose
- `core/auth/` contains no feature business ownership
- `core/home_owner/` contains no feature business ownership
- `app_router.dart` imports only canonical `features/**`, `shared/**`, `app/**`, or technical `core/**` paths
- no file under `apps/homeowner-app/lib` imports `package:app/presentation/`
- no file under `apps/homeowner-app/lib` imports `package:app/data/`
- no file under `apps/homeowner-app/lib` imports `package:app/screens/`
- the remaining homeowner app structure matches the repo architecture rules

## Immediate Next Step

Use the updated five-chat prompt pack and the updated coordination file as the only approved final migration workflow.
