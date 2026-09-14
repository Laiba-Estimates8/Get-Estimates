# Professional Interconnectivity Contract

Updated 2026-09-10. Root Firebase rules and functions remain authoritative. Not deployed in this session.

## Authorization And Bidding

- Marketplace discovery, project context and new bids require Auth, App Check, a Fabricator role, an unrestricted account and approved `fabricators_verification/{uid}` evidence. Global Designer approval is not a substitute.
- New responses, initial vendor chat summaries and project eligibility checks share a transaction. Same-operation retries repair missing historical summaries without overwriting subsequent messages.
- Existing response-history reads remain separate from new-bid authorization.
- Before rollout, inventory legacy approved Fabricators missing their role-specific KYC document. Restore only reviewed evidence; never synthesize approval from another role or a client claim.

## Messaging And Notifications

- Designer sends and parent summaries require a Designer/Architect role, approved canonical Designer KYC and an unrestricted user account. Historical reads and read receipts are separate. Bid sends recheck Fabricator approval, restrictions, participant ownership and blocks inside the message transaction.
- Both bid chat send callables require a 12-128 character `clientOperationId` using letters, digits, underscores or hyphens. The server hashes sender UID plus operation ID, checks payload identity and writes the message/summary atomically. Same-operation retries do not replace later chat previews. Updated Homeowner/Fabricator clients persist retry IDs, discard them only after successful acknowledgement, and do not separately rewrite summaries.
- Roll out these client changes with the backend. Older bid-chat clients without an operation ID must update; silently accepting unsafe legacy retries is not supported.
- Notification fallback fields use the first non-empty value before destination allowlisting.

- Either direction of `user_blocks` prevents new Designer inquiries/messages and parent message-summary updates. Historical reads and read receipts remain available.
- FCM preserves notification, story, owner, inquiry, bid and route identifiers. Clients accept bounded destinations and explicitly construct bid-chat arguments.
- Inquiry alerts open the existing Designer workspace; product alerts open the gallery. Exact inquiry/product deep links require separately approved navigation work. No block/report controls or new screens were added.

## Store Billing

- `prepareFabricatorStorePurchase` returns a stable opaque UUID for the authenticated UID. Flutter supplies it via `PurchaseParam.applicationUserName`, mapped by the installed plugins to Apple `appAccountToken` and Play's obfuscated account identifier.
- Verification requires `initiatingUid` to match the authenticated UID and independently validates the signed/store-returned account identifier.
- `store_account_bindings` and `store_purchase_chains` are server-only. The existing `verified_store_purchases` ledger retains legacy ownership. Apple original-transaction ownership and Play replacement-token ownership are checked transactionally.
- Verified notifications with no owner are retained in server-only `store_notification_recovery`. An hourly bounded job retries account resolution and escalates to retained manual review after 24 unsuccessful attempts. Structured pending/manual-review logs require a production alert destination; no alert-channel configuration has been deployed in this task.
- The legacy optional initiating-UID hint never replaces signed store ownership. Explicit mismatches remain denied; unbound receipts require pre-existing server ownership to restore.
- Apple notification V2 JWS signatures are verified before writes. Play Pub/Sub notifications trigger a fresh Developer API query; the notification type alone never grants access.
- Newest verified observations win. Old active receipts cannot overwrite later revoked/expired chains; old inactive chains cannot revoke a different current subscription.
- Verified Play replacements can supersede the current linked purchase even when their new interval expires sooner. Replaced chains retain a server-owned `replacedBy` fence so delayed receipts cannot reactivate the old plan. Ownership is checked against both the linked purchase and chain ledger.
- The client purchase listener is app-scoped. Account changes cannot apply receipt results to another user. Failed verification leaves purchases unacknowledged for recovery.

### Required Rollout

1. Deploy the coordinated backend and updated app. Old clients omitting `initiatingUid` cannot use the new verification contract.
2. Configure App Store Server Notifications V2 for production/sandbox using the deployed `fabricatorAppleSubscriptionNotification` endpoint.
3. Configure Play RTDN to `fabricator-play-subscriptions`, with least-privilege publisher IAM and Play Developer API access for the function runtime.
4. Verify the Apple numeric app ID, bundle ID, Play package ID and subscription products in the real store accounts.
5. Test purchase, delayed completion, restore, renewal, cancellation, grace, refund, duplicate delivery and account switching in store sandboxes. No real purchase or live store test ran here.
6. Reconcile historical missing notifications before rollout. No notification-history backfill or periodic store reconciliation job was added. Webhooks and existing expiry checks do not replace that operational recovery work.

References: [Apple account binding](https://developer.apple.com/documentation/appstoreservernotifications/appaccounttoken), [Play notification verification](https://developer.android.com/google/play/billing/rtdn-reference), [Play lifecycle](https://developer.android.com/google/play/billing/lifecycle/subscriptions).

## Catalog And Local Storage

- `catalog_state/current.updatedAt` is a public read-only freshness signal written by root publication/feed functions and owner withdrawal. View-count and timestamp-only changes do not invalidate the catalog.
- Both apps retain cached first paint and refresh in the background after a catalog change. Reads begun before a publication do not mark that later publication as cached.
- Applied catalog freshness is persisted as the exact server timestamp token (seconds/nanoseconds), captured before a complete fetch and acknowledged after cache persistence. Local wall-clock timestamps are used only for cache age, never compared with the server revision.
- Owner withdrawal also persists a local Fabricator tombstone. Serialized writes prevent stale refreshes from restoring that tile.
- Carousel cache reads and remote-page results apply the same tombstones for both professional roles. Mounted carousels reload through the existing use case when a local withdrawal is recorded; cursor state is retained and filtered counts are adjusted.
- Saved Fabricator estimates/projects are UID-scoped; account changes clear in-memory state. Unowned legacy device-wide records remain stored but are not assigned to a new login.
- Saved estimate/project read-modify-write mutations are serialized, including estimate deletion, so simultaneous saves do not overwrite one another.
- No composite index or Storage path changes are required. No production Auth/App Check bypass was introduced.

## Verification Boundary

Automated tests cover authorization, bid retry/atomicity invariants, both block directions, purchase ownership/stale receipt ordering, local account isolation and catalog withdrawal. They do not replace device QA, actual FCM delivery or signed store lifecycle tests. UI layout/style changes are outside this remediation.
