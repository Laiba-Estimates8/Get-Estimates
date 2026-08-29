# Inspiration Feed Pagination

## Status

Implemented in source; deploy Functions, Firestore rules/indexes, then invoke
`backfillInspirationFeed` with an admin/support account before releasing the
paginated mobile clients.

## Change

- Adds the server-owned `inspiration_feed` projection.
- Gallery records take precedence over linked product fallback records.
- Source write triggers keep the projection synchronized and remove inactive
  entries.
- `listInspirationFeed` returns stable, filtered pages with an exact
  deduplicated total.
- The backfill is idempotent and can be rerun safely.

## Compatibility And Rollback

The source `inspiration_gallery` and `products` collections are unchanged, so
released clients remain compatible. Rollback consists of disabling the new
Functions and leaving or deleting the derived feed; no source record is
modified by the migration.
