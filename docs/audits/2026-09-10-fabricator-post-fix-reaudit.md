# Fabricator / Designer Post-Fix Reaudit

Date: 2026-09-10
Original audit decision: Not ready for production sign-off. The findings below are preserved as historical evidence; subsequent authorized remediation is recorded next.

## Remediation And QA

All seven findings have been addressed locally without changing visual layout or styling:

| Finding | Remediation | Verification |
| --- | --- | --- |
| R01 | Canonical Designer role/KYC and account restrictions enforced on messages and summaries; bid sends recheck policy transactionally. | Approved positive controls; wrong role, rejected KYC and suspended senders denied; history remains readable. |
| R02 | Explicit linked replacement takes precedence over expiry ordering; replaced chains cannot reactivate. | Silver yearly to Gold monthly replacement and delayed old receipt emulator regression. |
| R03 | Persistent client operation IDs and atomic server message/summary writes for both apps; removed redundant Homeowner summary write. | Concurrent duplicate sends, changed-payload collision and Homeowner replay emulator checks; shared retry persistence test. |
| R04 | Local saved estimate/project mutations serialized per data source with owner guards retained. | Concurrent saves, save/delete interleaving, persistence reopening and existing account-switch tests. |
| R05 | Both carousel surfaces filter persistent tombstones, including stale remote results; live consumers reload through a use case. | Both-role carousel cache/withdrawal event and stale-write regression. |
| R06 | Empty optional fields no longer hide valid fallback destinations. | Normalized route/deepLink and product/design fallback tests. |
| R07 | Applied server revision persisted separately from local cache-age time in both apps. | Same-second revision precision, revision changing during fetch, persistence and offline read tests. |

Final QA results:
- Full Fabricator Flutter suite: 301 passed.
- Backend TypeScript build and unit suite: 47 passed.
- All eight root Firestore/Storage emulator regression scripts passed.
- Shared catalog suite: seven tests; shared chat suite: ten tests passed.
- Focused Homeowner bid/catalog/cache tests: four passed.
- App and shared-package analysis checked; no production deployment or native app rebuild performed.
- Initial failures from stricter KYC fixtures, Firestore expression-budget overhead and new mock methods were corrected; final emulator/Flutter runs passed. Test-double analysis warnings were removed through an injected revision reader rather than lint suppression.

Remaining boundaries: store console/IAM configuration, real signed store lifecycle and physical-device/push QA are still release gates, not covered by synthetic emulator receipts. Existing public Designer navigation/block UI feature gaps are unchanged. Backend rollout requires updated bid-chat clients providing clientOperationId, as well as the previously documented purchase initiatingUid contract. No commit or deploy was requested in this remediation turn.

## Scope And Method

Re-reviewed the current uncommitted remediation, not only the previous audit summary. Traced role access into Designer chat rules and bid callables; purchase binding into entitlement writes; owner withdrawal into gallery/carousel caches; account-scoped saved data mutations; notification mapping into routing; and shared catalog freshness in both apps.

Codebase Memory tools were not available in this session. The registry reports an August 31 index; targeted source searches and current local execution were used instead. This is a focused deep re-audit of integration boundaries, not a claim that every feature, native plugin or production state has been exhaustively tested.

## Confirmed Findings

### R01 [P1] Write authorization remains inconsistent across chat paths

Evidence:
- [Designer message authorization](/Volumes/ExternalDisk/Development/Get-Estimates/firestore.rules:1553) uses global user approval, not Designer role plus canonical architect_verification.
- [Designer summary writes](/Volumes/ExternalDisk/Development/Get-Estimates/firestore.rules:1486) check participant identity and blocks, but not account restrictions or KYC.
- [Bid chat access](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:264) returns immediately for an existing response; [send handler](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:920) does not apply the new restricted-account policy.

Emulator reproduced all three:
1. A Fabricator-only user with global approved status and rejected Designer KYC successfully wrote an architect message.
2. After that user was suspended, an architect chat summary update still succeeded.
3. A suspended Fabricator with an existing bid response successfully sent a bid chat message.

The summary is user-visible: Homeowner thread previews consume architectMessage. These are write-policy gaps, not a request to remove historical chat read access.

Required fix: enforce role-specific write permission consistently on message documents, summaries and Admin-SDK callables. Preserve participant history reads separately. Add negative tests for rejected role-specific KYC and suspended senders, including direct summary writes.

### R02 [P1] A valid replacement subscription can leave the wrong plan active

[Entitlement selection](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_store_billing.ts:218) discards an active different chain whenever its expiry precedes the current chain's expiry, even when linkedTransactionId explicitly identifies the replaced purchase. The ledger is updated and success is returned, but the subscription plan is unchanged.

Emulator: seeded Silver yearly with 300 days remaining, applied account-bound Gold monthly replacement with 30 days remaining and the old token as linkedTransactionId. Result: success true, stored plan still silver_yearly.

Required fix: distinguish explicit replacements from unrelated old chains. Replacement lineage and current store state must determine the entitlement; expiry ordering alone is insufficient. Add same-owner replacement/interval-change tests alongside existing cross-owner rejection tests. This probe exercised verified-state application, not a real signed store purchase.

### R03 [P2] Bid chat sends are not retry-safe or atomic with summaries

[Message creation](/Volumes/ExternalDisk/Development/Get-Estimates/backend/firebase/functions/src/fabricator_bid_submission.ts:934) uses an auto-ID add, followed by a separate summary write. [Client payload](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart:828) supplies no persistent operation/message ID.

Emulator: two identical submissions, including the same synthetic operation ID, created two messages. The handler ignores that ID. A response lost after persistence or a failed summary write therefore cannot be safely retried. The new atomic bid-submission fix does not cover subsequent chat messages.

Required fix: stable per-send operation ID, transactional message/summary update, and replay semantics. Align both Homeowner and Fabricator bid chat send endpoints; do not deduplicate distinct intentional messages by text.

### R04 [P2] Concurrent local saves lose estimates and projects

[Saved estimate mutation](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/estimates/shared/data/datasources/saved_estimates_local_datasource.dart:59) and [saved project mutation](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/estimates/shared/data/datasources/saved_projects_local_datasource.dart:58) each clone the same pre-write cache, then replace and persist it without serialization.

Flutter probes: two concurrent successful saves for IDs a and b left only b, for both estimates and projects. Account isolation tests pass but do not cover this race.

Required fix: serialize owner-scoped read-modify-write operations (including deletes), preserve session checks, and test concurrent saves plus save/delete interleavings.

### R05 [P2] Owner-deleted designs remain in the home carousel cache

[Withdrawal](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart:184) filters the full gallery, while [carousel deserialization](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/inspiration_gallery/data/datasources/inspiration_gallery_local_datasource.dart:202) does not apply withdrawal tombstones. Repository cache-first carousel returns this page.

Flutter probe: after owner deletion, full gallery was empty but Designer carousel still returned the deleted design. The same carousel reader serves both roles.

Required fix: invalidate/filter both role carousel caches and propagate current withdrawal state to existing carousel consumers, including count/cursor handling. Keep purchased-media retention separate from listing visibility.

### R06 [P2] Empty notification fields suppress valid fallback destinations

[Notification mapper](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/notifications/data/datasources/notifications_remote_datasource.dart:259) creates empty strings for absent optional fields. [Destination resolver](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/notifications/application/notification_destination.dart:27) uses null coalescing, so empty route masks a valid deepLink. The productId/designId fallback has the same defect at line 21.

Flutter probe: deepLink-only project payload opens projects; the equivalent normalized payload with route set to an empty string opens notifications instead.

Required fix: select the first non-empty validated value. Test producer-to-mapper-to-router equivalence, not only hand-built router payloads. This can be fixed without changing UI.

### R07 [P2] Catalog freshness compares server timestamps with device time

[Shared freshness comparison](/Volumes/ExternalDisk/Development/Get-Estimates/packages/get_estimates_catalog/lib/src/catalog_revision.dart:27), [Fabricator subscriber](/Volumes/ExternalDisk/Development/Get-Estimates/apps/fabricator-app/lib/features/inspiration_gallery/data/repositories/inspiration_gallery_repository_impl.dart:43), and [Homeowner subscriber](/Volumes/ExternalDisk/Development/Get-Estimates/apps/homeowner-app/lib/features/inspiration_gallery/data/repositories/inspiration_gallery_catalog_repository_impl.dart:53) compare server updatedAt against cache timestamps originating from device DateTime.now.

Source-confirmed edge case: a device clock ahead of the server can ignore later publications/withdrawals; a clock behind the server can cause repeated full refreshes. This was not a live clock-skew device experiment.

Required fix: persist the actual server revision associated with the fetched catalog. Keep local cache-age timing separate; do not compare clocks from different authorities.

## Remaining Release Gates And Architecture Work

- Store console endpoints, Play publisher IAM, signed lifecycle delivery, receipt restore and historical reconciliation remain unverified. Missing-owner notifications currently return success without a durable unmatched-event record; add operational recovery/alerting rather than relying solely on future delivery.
- Old clients omit initiatingUid and are explicitly rejected by the new purchase verifier. Plan migration/minimum-version handling before deploying; do not loosen ownership checks as a shortcut.
- Reconcile legacy approved users missing canonical role-specific KYC using reviewed evidence.
- Public Designer profile navigation, block/report controls and exact inquiry/product deep links remain previously documented feature gaps.
- Three inspected presentation files still access Firestore directly: role_selection_page.dart:79, architect_approval_pending_page.dart:33, fabricator_public_profile_page.dart:445. Move these behind repositories/ViewModels incrementally; no visual redesign is required.
- Native camera/video, slow-network verification upload, FCM delivery, store sandbox transactions and device account switching were not rerun in this audit. Prior tests do not certify current production behavior.

## Verification Performed This Audit

- Rebuilt TypeScript and reran backend unit tests: 47 passed.
- Firestore demo emulator probes confirmed Designer role/KYC bypass, suspended Designer summary writes, suspended bid chat sends, duplicate bid chat retries, and wrong replacement-plan selection.
- Four temporary Flutter diagnostic tests reproduced notification fallback failure, concurrent estimate loss, concurrent project loss and stale carousel withdrawal.
- Diagnostic tests intentionally assert the observed defective behavior so the probe can complete; their passing result is evidence of reproduction, not feature correctness.
- Probe files: /tmp/get-estimates-reaudit.cjs and /tmp/get_estimates_reaudit_test.dart.
- Previous remediation results (297 Flutter tests and eight emulator suites) were not all rerun; newly added edge-case probes expose coverage gaps despite that green baseline.
- No live data, App Check enforcement, release artifacts, UI, commit or deployment changed.

## Priority

Fix R01 and R02 before production rollout. Then R03-R07 with permanent regression tests. Complete store/device operational gates before declaring end-to-end production readiness.
