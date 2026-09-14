# Home Carousel Category Contract

The `listInspirationFeed` callable serves Homeowner, Fabricator and Designer
carousel surfaces from the root-owned `inspiration_feed` projection.

- All carousel queries require `categoryId == space_designer`, active status,
  `carouselThumbnailReady == true`, and the existing surface visibility flag.
- Page reads and count aggregation share the same base query. Category filtering
  must happen before pagination, not by discarding unrelated rows after a page.
- DTOs use validated published 400px-or-smaller WebP derivatives under
  `carousel_thumbnails/v1/`. Private draft images and full-size originals are not
  thumbnail fallbacks. Detail hydration remains separate.
- General Inspiration Gallery data is not removed or category-restricted by this
  contract. Admin publishing and Office Suite permissions are unchanged.
- Mobile cache namespace `spaceDesigner.v2` avoids reusing old mixed-category
  carousel pages. Existing gallery and customer-data caches remain untouched.

## Rollout

Deploy the three additional root `firestore.indexes.json` carousel category
indexes and wait for readiness before deploying `listInspirationFeed`. Retain
existing indexes for older query shapes. Then ship/reload the mobile cache-key
updates. Existing app versions refresh their older carousel cache after its
five-minute TTL, but may retain it offline until updated.

No feed backfill or product deletion is required for existing normalized
`space_designer` projection records. Confirm live category counts and thumbnail
availability during deployment. Automated emulator tests use stubbed derivative
generation and do not establish live Storage object availability.
