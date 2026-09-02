# Cache-First Inspiration Media V2

## Scope

This migration aligns Homeowner, Fabricator, and Designer inspiration media on
one cache-first Flutter implementation and one server-owned derivative contract.

## Schema Additions

The `inspiration_gallery`, `products`, and `inspiration_feed` records may carry:

- `originalStoragePath`
- `thumbnailStoragePath`
- `previewStoragePath`
- `thumbnailUrl`
- `previewImageUrl`
- `contentVersion`
- `originalMimeType` / `originalByteSize`
- `thumbnailMimeType` / `thumbnailByteSize`
- `previewMimeType` / `previewByteSize`
- `thumbnailWidth` / `thumbnailHeight`
- `previewWidth`
- `previewHeight`

The `inspiration_feed` projection also stores explicit Homeowner, Fabricator,
and Designer visibility booleans for indexed role-aware carousel reads.

## Rollout

1. Deploy Firestore indexes.
2. Deploy Functions, including thumbnail stamping and feed synchronization.
3. Deploy the root Resize Images extension configuration to generate 400x400
   and 960x640 WebP derivatives.
4. Run `npm run migrate-inspiration-media-dry-run` from the Functions folder.
5. Review missing originals, then run `npm run migrate-inspiration-media-execute`.
6. Wait for the extension and stamp Function to complete every retriggered item.
7. Deploy the Admin Panel so future writes preserve derivative metadata.
8. Release Homeowner and Fabricator mobile builds.

The migration is additive. Original URLs remain available as rendering
fallbacks while generated derivatives are created.

## Rollback

Mobile clients can continue rendering `imageUrl` and gallery originals. The new
fields and indexes can remain in place if the client release is rolled back.
The previous 400x400 JPEG derivatives remain readable throughout rollout and
can be restored in metadata without regenerating originals.
