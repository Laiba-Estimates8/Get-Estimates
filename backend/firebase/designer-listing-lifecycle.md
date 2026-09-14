# Designer Listing Lifecycle

## Shared Ownership

Admin publication copies `creatorUid` and `creatorRole: designer` from the
designer draft into `inspiration_gallery`. Existing publications remain supported
through their `uid`, `createdBy`, `ownerRole`, `role`, and `architect_design` type.
No bulk backfill is required for those existing records.

Both mobile apps use `packages/get_estimates_catalog` to resolve the opened
listing and subscribe to `architect_public_profiles/{uid}`. Names and avatars
come from this root-authoritative public projection, not stale route payloads.
Verification requires approved verification/account status and a complete
profile. Missing or inaccessible profiles show Designer without a badge.
Catalog list loading does not issue a profile lookup per tile.

## Owner Withdrawal

`deleteDesignerListing` requires Firebase Auth and App Check. It verifies the
draft owner and publication linkage in a transaction. Pending, rejected, and
approved listings can be withdrawn; repeated requests are idempotent. Current
`product_drafts` and legacy `drafts` are supported.

The server writes `status: deleted`, `deletedAt`, and `deletedByUid` tombstones,
withdraws the linked publication and any verified owned product, and removes
their feed records. Admin publication rejects tombstones. Feed projection reads
and writes are transactional so delayed triggers cannot restore withdrawn cards.
Media is retained to avoid breaking existing purchased assets. This is listing
withdrawal, not permanent deletion of purchase history or media.

No broader client write permission or new index is required. Root
`firestore.rules`, `firestore.indexes.json`, and `storage.rules` remain the policy
authority. Do not copy this server policy into an app-local rules file.

## Rollout And Limits

Deploy the new callable and changed feed functions, then publish Admin and mobile
changes. This implementation has not been deployed by this task. Existing
catalog caches may retain tiles until refresh; live detail metadata rejects the
withdrawn listing and disables its primary action. Physical-device UI QA and
production rollout remain pending. Unpublished media cleanup is not included.
