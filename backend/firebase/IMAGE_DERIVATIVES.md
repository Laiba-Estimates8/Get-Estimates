# Inspiration Image Derivatives

The root `extensions/storage-resize-images.env` file is authoritative for the
shared Homeowner, Fabricator, and Designer image pipeline.

The configured Resize Images extension writes versioned public derivatives next
to each original:

- `{dir}/thumbnails/{stem}_400x400.webp` for gallery tiles.
- `{dir}/thumbnails/{stem}_960x640.webp` for homepage carousels.

Both variants preserve aspect ratio with `fit: cover`, never enlarge a smaller
source, and use immutable one-year cache headers. The original remains available
as the migration and error fallback.

Deploy this configuration from the repository root only:

```sh
firebase deploy --only extensions:storage-resize-images --project get-estimates-pk
```

Deploy the shared Firestore indexes and Firebase Functions before changing the
extension, then run the documented metadata migration after both variants have
been generated.
