# Homeowner Clean Architecture Audit

Audit date: `2026-07-06`

This document checks whether the homeowner app migration is fully complete against [ARCHITECTURE.md](../../../../agent-rules-skills/architecture/ARCHITECTURE.md).

## Verdict

The homeowner migration is not fully done.

The app is in a strong partial-migration state:

- `lib/shared/` exists
- multiple feature slices now exist
- auth, shell, shared UI, and several domain slices have already started moving to the target shape

But the app still contains major legacy structure that prevents full clean-architecture completion:

- `lib/presentation/`
- `lib/data/`
- `lib/screens/`
- business-heavy `lib/core/auth/`
- business-heavy `lib/core/home_owner/`

## Measured Legacy Footprint

- `lib/presentation/`: 71 files
- `lib/data/`: 7 files
- `lib/core/auth/`: 10 files
- `lib/core/home_owner/`: 30 files
- `lib/screens/`: 1 file

## What Is Already Aligned

- `lib/app/` is present and active
- `lib/shared/` exists and has started absorbing shared UI/presentation helpers
- `features/auth/` exists with repository, use cases, and Cubits
- `features/shell/` exists
- `features/bid_projects/` exists
- `features/profile/`, `features/notifications/`, `features/projects/`, `features/messaging/`, `features/inspiration_gallery/`, `features/ai_chat/`, `features/checkout/`, and `features/space_designer/` now exist in some form
- `features/estimates/shared/` exists as an early estimate-domain migration surface

## What Still Blocks Full Completion

### Legacy UI Layer Still Exists

The app still has legacy screens and widgets under:

- `lib/presentation/pages/auth/`
- `lib/presentation/pages/onboarding/`
- `lib/presentation/pages/roles/`
- `lib/presentation/widgets/`

This means the app still relies on a monolithic presentation layer instead of feature-owned presentation folders.

### Legacy Data Layer Still Exists

The app still has legacy services and adapters under:

- `lib/data/repositories/`
- `lib/data/services/`

These must move behind feature-owned data layers or into technical `core/` only when they are truly cross-feature infrastructure.

### Business Logic Still Lives In `core/`

`core/auth/` and `core/home_owner/` still contain business-oriented helpers, stores, navigation helpers, and feature rules that should be redistributed into:

- `features/auth/`
- `features/notifications/`
- `features/messaging/`
- `features/projects/`
- `features/inspiration_gallery/`
- `features/checkout/`
- `features/estimates/*`
- `features/space_designer/`

### Estimates Are Not Fully Split By Feature

The estimate area still depends on large legacy role pages and old data/core helpers. The target architecture expects estimate work to be owned through feature sub-slices such as:

- `features/estimates/windows/`
- `features/estimates/main_gate/`
- `features/estimates/safety_grills/`
- `features/estimates/aluminum_panels/`
- `features/estimates/ceilings/`
- `features/estimates/wardrobe_panels/`
- `features/estimates/preview/`
- `features/estimates/saved_estimates/`

### Compatibility Adapters Still Exist

Some migrations are intentionally using compatibility adapters to keep routes and imports stable. That is acceptable during migration, but it means the app is not yet in the final state.

## Remaining Legacy Role Pages

Examples still under `lib/presentation/pages/roles/`:

- estimate flows
- inspiration gallery screens
- AI chat screen
- profile screens
- project and notification screens
- chat and bid detail screens
- space designer screen

These still need to move fully into feature-owned presentation folders before legacy presentation can be deleted.

## Deletion Readiness

Do not delete the legacy folders yet.

Deletion is only safe when all of these are true:

- no route points to `lib/presentation/**`
- no import points to `lib/data/**`
- no import points to `lib/screens/**`
- `core/auth/` contains only truly technical auth helpers or is fully emptied
- `core/home_owner/` contains only truly technical cross-feature helpers or is fully emptied
- the moved feature slices pass analyzer and route smoke checks

## Final Conclusion

The migration is clearly progressing and already has meaningful architecture wins.

However, the homeowner app is still in the middle of migration, not at the end of migration.

The correct next step is:

- finish the remaining feature migrations
- verify import and route cutovers
- only then delete the legacy folders
