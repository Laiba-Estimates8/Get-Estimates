# Private Catalog Draft Media

## Authority And Scope

Project: `get-estimates-pk`. Root Storage and Firestore rules remain authoritative. No indexes or app-local rule copies changed.

## Contract

- `uploadCatalogDraftMedia` requires an authenticated catalog reviewer, a real unpublished draft ID, canonical base64, at most 10 MB of bytes, and a supported JPEG/PNG/WebP image under the pixel limit.
- Server-owned uploads live at `catalog_draft_media/{draftId}/{uuid}.{format}`. The Admin Storage SDK writes no Firebase bearer download token. Client create/update is denied; reviewer deletion remains allowed.
- Returned image URLs use the Firebase media endpoint without a token. Before publication, admin previews retrieve bytes using authenticated `getBlob` and revoke temporary browser object URLs on unmount.
- Public reads require an active `inspiration_gallery/draft_product_drafts_{draftId}` or `inspiration_gallery/draft_drafts_{draftId}` publication. Withdrawal stops new public reads.
- Feed thumbnail generation accepts this source prefix only after normal publication visibility checks.
- `private_catalog_quarantine/**` is readable only by administrators via Storage rules, and client writes are denied.

## Applied Migration

Owner explicitly authorized production migration. The full product, gallery, feed and two draft collections were scanned before changing any media. Two unreferenced legacy images were copied to private quarantine, checksum/size verified, stripped of tokens and removed using source-generation preconditions. Original generations: `1784607742106530`, `1784607750901189`. Backup generations: `1788886271332316`, `1788886274844050`.

Anonymous original-image access returned 404; private-backup access returned 403. No catalog documents were rewritten. No explicitly locked paid-original flags were found in the inspected catalog. Paid-original delivery is not certified by this migration.

## Deployment And Recovery

The upload callable, two catalog feed triggers, shared rules, and admin hosting deployed successfully. Catalog deployment temporarily used `lib/catalog_media_entrypoint.js` to avoid resolving unrelated WhatsApp secrets; `package.json` was restored to `lib/index.js` afterward. Never use the isolated entrypoint for an unfiltered full-functions deploy.

Quarantine copies retain the source bytes. An authorized operator can recover an explicitly identified object from `private_catalog_quarantine/` after reviewing its intended visibility. Do not restore all quarantine objects to public paths. Keep unpublished images on the new tokenless path.

## Verification

All six emulator suites pass, including private-before-publication and private-after-withdrawal cases. Backend unit tests, admin tests/lint/build, both mobile analyzers and both full mobile test suites pass. Authenticated browser and physical-device release acceptance remain separate checks.
