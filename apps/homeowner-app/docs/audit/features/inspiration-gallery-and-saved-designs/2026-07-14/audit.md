# Inspiration Gallery And Saved Designs Audit

Date: 2026-07-14
Audit Number: 2026-07-14-02-05
Feature Group: Inspiration gallery, product details, cached catalog, and saved designs
Scope: `apps/homeowner-app/lib/features/inspiration_gallery`

## Summary

This feature group drives discovery, browsing, saved design behavior, and several routes into checkout and architecture-specific flows. It is also one of the most visually sensitive parts of the app, so performance problems show up immediately as jitter, stretching, reload flashes, or broken return navigation.

## Key Files Reviewed

- `features/inspiration_gallery/data/repositories/inspiration_gallery_catalog_repository_impl.dart`
- `features/inspiration_gallery/data/repositories/inspiration_gallery_session_repository.dart`
- `features/inspiration_gallery/data/repositories/inspiration_wishlist_repository_impl.dart`
- `features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart`
- `features/inspiration_gallery/data/datasources/inspiration_gallery_remote_data_source.dart`
- `features/inspiration_gallery/data/datasources/saved_designs_local_datasource.dart`
- `features/inspiration_gallery/data/local_models/homeowner_inspiration_gallery_local_model.dart`
- `features/inspiration_gallery/data/local_models/homeowner_saved_design_local_model.dart`
- `features/inspiration_gallery/data/sync/saved_design_sync_handler.dart`
- `features/inspiration_gallery/presentation/pages/home_owner_inspiration_gallery_page.dart`
- `features/inspiration_gallery/presentation/pages/home_owner_inspiration_product_details_page.dart`

## Strengths

- The local gallery model already carries rich metadata including aspect ratio, categories, gallery images, fallback URLs, and source payload.
- Saved designs have local models and sync handling.
- The feature has enough structure to support real offline browsing and stable render behavior.

## Risks

- The gallery can still jitter if refresh clears visible rows or if layout recalculates during scroll.
- Product details can still stretch or crop if the UI does not consistently honor cached image ratio and route context.
- Wishlist state can rebuild too much UI if change-notification scope is too broad.
- Cached details must remain sufficient to open a product page even when remote Firestore is temporarily unavailable.

## Recommendations

- Keep gallery UI local-first and treat remote refresh as a cache update, not a page reset.
- Use stable card keys and known aspect-ratio metadata before image decode completes.
- Prefer thumbnail-sized images or bounded decode dimensions for gallery cards.
- Keep category and subcategory filters user-facing; avoid hidden stale tag filters affecting results.

## Verification Checklist

- Cold start offline with a previously cached gallery still shows rows.
- Refresh does not wipe visible content into placeholders.
- Square and portrait images render without forced tall stretching.
- Saved design toggle works offline and reconciles later.
- Opening from Home and opening from Gallery preserve the correct back destination.
