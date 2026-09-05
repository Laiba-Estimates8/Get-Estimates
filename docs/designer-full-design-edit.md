# Designer full design editing

The fabricator app opens the upload form with an existing product_drafts document ID, photos, title, taxonomy IDs, category tags, keywords and rich description. The Cubit submits through SubmitDesignUpload and WorkspaceDesignUploadRepository to the existing workspace data adapter.

Updates retain document identity, owner, creation date, moderation status, source and features. Existing image URLs must belong to the fetched draft; only new local pictures upload under architect_designs/{uid}. Removed images are detached from the draft, not deleted from Storage during editing. Ownership and unpublished status are checked before uploads and enforced again by Firestore at commit. Failed saves retain the form for retry; persistent offline edit queuing is not implemented.

Root firestore.rules expands only the unpublished owner update allowlist for product_drafts. Owner identity, approval fields and publication fields remain immutable to the owner. Approved designs cannot be edited or deleted through these owner controls. Admin code and moderation permissions are unchanged. No new collections, indexes or Storage policies are introduced.

## Admin image compatibility

Designer writes synchronize assetUrl/assetUrls/assetPath/assetPaths with imageUrl/imageUrls/galleryImageUrls/thumbnailUrl/storagePath. The first picture is the cover in both clients. The unchanged admin product_drafts reader uses the image fields; asset-only records need these aliases populated. Owner edit rules allow these image aliases without allowing moderation or ownership changes.
