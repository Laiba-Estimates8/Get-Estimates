# Verified Homepage Carousel Thumbnails

Only the homepage carousels change. Gallery originals and existing draft media
remain unchanged and private where already private.

## Contract

The server owns `inspiration_feed/{id}.carouselThumbnailReady` and
`carouselThumbnail` (`url`, `storagePath`, `width`, `height`, `byteSize`,
`contentVersion`). Published source writes generate an EXIF-stripped WebP at
most 400 pixels per side. Generation is bounded to same-bucket catalog paths.
Immutable paths include a hash of the source path and Storage generation.

`carousel_thumbnails/v1/{hash}.webp` permits public reads and no client writes.
The Resize Images extension and its draft exclusions are unchanged. Only a
published catalog source can generate a carousel derivative. Drafts are not
made public, and originals are not returned by the carousel endpoint.

Callable schema version 3 returns only ready records. All image URL aliases
refer to the verified thumbnail; there is no original/preview fallback.
The clients reject non-carousel URLs and use a new carousel-only cache version.
Existing gallery caches and image rendering remain unchanged.

## Rollout

1. Deploy root indexes and Storage rules; retain old indexes for compatibility.
2. Build Functions, run `node tools/backfill-carousel-thumbnails.js` (read-only).
3. Pilot with `--execute --limit=3`, check HTTP 200 and decoded WebP dimensions.
4. Run `--execute` to backfill all published feed records. Reruns reuse derivatives.
5. Deploy both feed synchronization triggers and `backfillInspirationFeed`.
6. Deploy `listInspirationFeed` after the indexes and thumbnails are ready.
7. Release both apps to invalidate stale carousel metadata and remove fallback paths.

`tools/deploy-carousel.js` builds a temporary deployment bundle using the root
Firebase source, codebase and project. Its explicit function allowlist avoids
unrelated secret requirements. It does not edit root deployment configuration.

## Validation

Verify every ready record points into the dedicated derivative prefix. Check
live callable pages for all three roles, HTTP responses and decoded dimensions.
Unreadable sources remain unavailable instead of exposing an original image.

## Execution Results (2026-09-03)

- Dry run: 893 eligible records.
- Executed migration: 893 ready; zero unavailable, skipped or failed.
- Root Storage rules and indexes and all four carousel Functions deployed.
- Thirty live image responses across two pages for each role returned HTTP 200
  and decoded as WebP bounded to 400 pixels, with no original URLs in the DTOs.
- Backend, shared-media and focused app tests and emulator security tests passed;
  both app analyzers passed. Updated app builds still need packaging and release.
