# Audit Remediation - 2026-09-08

## Status

The concrete fixes below are implemented and automated checks are passing. This is not a claim that every architectural recommendation has been completed or that the applications contain no undiscovered defects. No store submission, payment-provider certification, or physical-device release certification was performed in this session.

## Implemented

- Homeowner messaging subscriptions and cached inbox hydration now reject results belonging to an obsolete authentication session, including rapid account switches.
- Both designer chat composers preserve text entered while an earlier message is awaiting acknowledgement.
- Designer inbox previews select the latest sender's message instead of always preferring the homeowner's text.
- Designer read receipts require the current foreground route and the bottom of the conversation. Transactions prevent a newer unseen message from being acknowledged and preserve monotonic read timestamps. Receipt persistence is in the data layer.
- Professional conversation screens initially load the latest 50 messages and expose earlier history explicitly. Public fabricator chat no longer jumps to the bottom on every rebuild.
- Public fabricator thread creation time is written only when the thread is created.
- Product sharing uses a bounded transaction, persisted retry identity, and in-flight deduplication. An uncertain retry reads the same message ID before writing. Users may close a slow picker; the asynchronous completion cannot update a disposed Cubit.
- Product hydration consumes the refreshed server result, falls back to cache only for connectivity failures, and does not revive missing/withdrawn linked products through a gallery snapshot.
- Designer projects retain typed identity, full description, and all uploaded image URLs. Details retain the existing product-style layout and allow paging through the image set.
- Shared Firestore rules bound photo/product payloads and reject malformed product snapshots, missing attachments, unsupported local image URLs, and non-participant writes.
- Reviewer draft image uploads use a privileged server endpoint without Firebase bearer download tokens. Authenticated admin previews use blob URLs that are revoked on unmount. Public reads are permitted only when the corresponding publication is active.
- Backend unit tests now run in the production CI workflow and the local full-readiness script. CI pins Flutter 3.47.0, the SDK used for these mobile tests.

## Production Media Inventory

The production project was queried read-only before migration:

| Collection | Documents |
| --- | ---: |
| products | 2,216 |
| inspiration_gallery | 4,044 |
| inspiration_feed | 1,074 |
| product_drafts | 360 |
| drafts | 0 |

No explicit true `lockedUntilPurchase` or `architectureLayoutLocked` flags were found in the product/gallery/draft inventory. This does not establish a secure paid-original delivery architecture: client-side blur must not be treated as an authorization boundary for future paid layouts.

Two legacy draft Storage objects were found without references in those five collections. With owner authorization, they were copied to `private_catalog_quarantine/`, verified by size and MD5 checksum, stripped of download tokens, and removed from their old public locations. The original generations were `1784607742106530` and `1784607750901189`; verified backup generations are `1788886271332316` and `1788886274844050`.

Anonymous verification of the original image returned HTTP 404; its private backup returned HTTP 403. The bucket IAM policy contained no `allUsers` binding. Soft-delete retention is seven days. Recovery copies remain available to authorized operators.

The repeatable migration script is `scripts/quarantine_legacy_draft_media.mjs`. It defaults to read-only, scans all pages, refuses referenced media, verifies backup checksums, and uses generation preconditions before deletion.

## Verification

| Check | Result |
| --- | --- |
| Homeowner full Flutter suite | PASS, 156 tests |
| Professional app full Flutter suite | PASS, 258 tests |
| Additional homeowner picker/project regression run | PASS, 14 tests including the added pending-close case |
| Both mobile analyzers, fatal infos enabled | PASS |
| Backend build and unit tests | PASS, 34 tests |
| Shared Firestore/Storage emulator suites | PASS, all six configured suites |
| Admin unit tests | PASS, 91 tests |
| Admin lint and production build | PASS |
| Repository static production gates | PASS, all nine checks |
| Whitespace/diff validation | PASS |
| Homeowner simulator restart | PASS; launch screen screenshot inspected |

The Firebase emulator requires Java 21; the first attempt with the default Java environment failed before tests started. Rerunning with the installed OpenJDK 21 succeeded. A draft-token rule prototype was rejected by the emulator because Firebase reserves that metadata; it was replaced by server-owned uploads, then the complete emulator suite passed.

## Remaining Boundaries

- Large legacy pages, direct snapshot queries, duplicated chat renderers, and the global safe-area override remain structural migration work. They were not broadly rewritten because that would require a separately verified screen-by-screen migration to preserve UI/UX.
- History loading is bounded initially and expanded on demand; it is not yet a fully cursor-paginated, disk-backed chat repository.
- Complete paid-original access control needs private originals and server-verified delivery before paid layout locking is enabled. The current catalog contained no explicitly locked originals to migrate.
- Account-switch timing, read receipts, multi-device delivery, and long offline sessions still need physical-device acceptance testing. Passing unit/widget/emulator tests does not prove every live-device sequence.
- App Store/Play billing, restores, refunds, push delivery on physical devices, and store submission were not exercised.
- Root Firestore compilation reports existing warnings in unrelated Office/legacy helpers. Compilation and emulator tests pass, but those warnings are not certified resolved here.
- The default all-functions entrypoint is blocked by the existing missing `WHATCHIMP_WEBHOOK_SECRET` deployment configuration. Catalog-only deployment uses the isolated catalog entrypoint and does not invent or change that secret.

## Rollout

Production quarantine completed. The catalog upload callable and both catalog feed triggers deployed successfully using the isolated entrypoint. Shared Firestore/Storage rules and admin hosting also deployed successfully. The upload callable uses concurrency 1, 512 MiB memory, a 120-second timeout and at most three instances to bound image-processing memory pressure. The package default entrypoint was restored to `lib/index.js` after the scoped deployment.

Live verification confirms the callable is ACTIVE with those resource limits. An anonymous callable request returned HTTP 401 / UNAUTHENTICATED. Authenticated reviewer upload/publish/withdraw still requires browser acceptance testing; no synthetic review document was added to production.
