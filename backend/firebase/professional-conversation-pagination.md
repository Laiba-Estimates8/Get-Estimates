# Professional Conversation Pagination

## Shared Client Contract

`packages/get_estimates_chat` owns the typed Designer conversation repository,
use cases, and Cubit used by the homeowner and professional applications.
The existing `architect_inquiries/{id}/messages/{messageId}` schema is unchanged.
No composite index is required: queries order by `createdAt` and Firestore's
implicit document-ID tiebreaker.

- The live window contains at most 50 messages.
- Earlier history uses a document cursor and fetches 50 additional rows per request.
- A reconnect that advances beyond the live window backfills the intervening
  range in bounded pages. Rows are deduplicated by document ID.
- Native Firestore persistence supplies cached messages. An incomplete offline
  result does not mark server history exhausted.
- The repository is tied to the authenticated owner at creation. Sign-out or
  account switching invalidates the session and clears visible rows.
- Message and parent preview writes are transactional. Retry IDs persist locally
  under a SHA-256 digest of owner, thread, text and photo content; uncertain
  retries read the same message document before writing.
- A 12-second acknowledgement timeout is not a definitive delivery failure.
  No persistent offline text/photo outbox is claimed; retry after reconnecting.
- Read receipts cannot advance past the latest visible acknowledged message.
  Presentation supplies foreground-route and scroll-position gating.

The public Fabricator conversation still uses its existing repository and
expanding history limit. It has not been migrated to this Designer adapter.

## Verification

Shared tests cover pagination, equal timestamps, a burst larger than the live
window, account-switch isolation, message/preview atomicity, payload bounds,
deletion, unseen-message receipts, and persisted retry identity.
