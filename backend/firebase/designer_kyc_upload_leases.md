# Designer KYC Upload Leases (2026-09-04)

Status: additive implementation, NOT deployed. This supersedes the orphan-cleanup
follow-up only for new opt-in uploads. No legacy backfill or bucket listing is allowed.

## Contract

- Collection: `designer_kyc_upload_leases/{leaseId}`. ID is a Firestore-generated
  20-character alphanumeric ID, allocated once per submission attempt.
- Storage: `architects/credentials_leased/{uid}/{leaseId}/document`, default Firebase
  bucket. Never use `architects/credentials/{uid}/...` for lease cleanup.
- Initial fields: `schemaVersion: 1`, `ownerUid`, exact `storagePath`,
  `state: pending`, `createdAt` (server timestamp). Server-acknowledged creation
  precedes upload. Expiry is derived from `createdAt + 24 hours`; there is no
  client-editable expiry or lease renewal.
- Object metadata: `ownerUid`, `kycLeaseId`, `kycLeaseVersion: "1"` (and legacy role
  metadata). Storage creates require this exact live pending lease, correct owner,
  unexpired server time, positive size at most 10 MiB, and PDF/image content type.
  Updates/deletes are denied to all client roles. Existing legacy permissions stay
  unchanged.
- `architect_verification/{uid}.credentialUploadLeaseId` is optional for old
  clients, required for a leased path. The repository `submit` transaction reads
  the lease and verification revision, replaces the verification, and updates the
  lease to `attached` with `attachedAt` (server timestamp) and `submissionRevision`.
  Both sides validate the post-commit relationship using `getAfter`.
- An attached lease is immutable, including after rejection, resubmission, review,
  or removal of the current verification. Previous reviewed evidence is retained.
  No client can create an attached lease, attach an arbitrary path, reset a claim,
  renew a lease, or delete its ledger.

## Cleanup And Recovery

`cleanupOrphanDesignerKycUploads` runs every 30 minutes. `sweepKycUploads` reads up
to 100 expired pending leases and 100 due deletion claims per invocation, ordered
by the relevant timestamp. Root indexes cover `(state, createdAt)` and
`(state, nextAttemptAt)`. The oldest eligible backlog drains over subsequent runs.

`claimKycUpload` reads the ledger and owner verification transactionally. It
preserves attached markers and any current path/lease reference, then irreversibly
claims `pending -> deleting` using `claimToken` and a ten-minute retry timestamp.
Submission writes this same document, so a stale scheduler query cannot defeat a
successful attachment. `retained` is a terminal manual-review state for malformed
leases, unexpected attachment markers, references, or object-metadata mismatch.

`cleanupKycUpload` only deletes that exact canonical opt-in path and only with
matching metadata plus an object-generation precondition. Generation values remain
strings; no lossy numeric conversion or unconditional-delete fallback. A 404 is
success; 403/412/transient errors keep a retryable claim. Claim tokens fence delayed
worker completion writes. Errors log codes only, not evidence paths or metadata.

Successful deletion or absence leaves `state: deleting`, `lastCheckedAt` and
`nextAttemptAt` 24 hours later. These permanent tombstones continue checking for
late resumable uploads that were authorized before expiry. New attempts after
expiry/claim are denied by Storage rules. A crash after claim, after deletion, or
before ledger acknowledgment is retried safely. Do NOT TTL/delete tombstones or
attached leases, and do NOT reopen a deleting lease. Tombstone probes incur
ongoing reads and Storage metadata calls; monitor backlog and cost.

## Compatibility And Integration

- Old clients continue uploading and submitting legacy credentials without leases.
  The scheduler never inventories or deletes legacy/untracked objects.
- This repository-only slice intentionally does not modify bootstrap or the general
  outbox. Interrupted pending submissions expire; users can select and submit the
  document again. Offline upload is not queued. A transaction timeout is ambiguous:
  never perform compensating client deletion; an actual commit preserves the lease.
- Parent rollout: deploy root rules and both indexes before distributing the new
  client; export `cleanupOrphanDesignerKycUploads` from `src/index.ts` (included).
  Parent should add that exact function to its scoped deployment helper. No deploy
  or commit was performed by this change.
- Account deletion integration (parent-owned): add `architects/credentials_leased`
  to `STORAGE_PREFIXES` under the same explicit private-evidence erasure policy as
  legacy credentials. This erasure flow may delete attached files; orphan cleanup
  may not. Preserve pending/deleting leases unchanged so late finalization is
  cleaned. Preserve attached ledger `state`, `ownerUid`, `storagePath`, `attachedAt`
  and `submissionRevision`; optionally add server-only `accountDeletedAt` after
  successful purge. Do not put the ledger in owner-query recursive deletion or
  convert attached records to pending/deleting. An audit marker alone does not
  revoke upload authorization: account erasure must retain its existing auth and
  account-lifecycle protections, and any pending late bytes are eventually cleaned.
- Office reader checked: `apps/office_suite/lib/modules/architects/screens/architects_screen.dart`
  passes the stored path directly to `FirebaseStorage.instance.ref(path)`.
  `apps/office_suite/lib/modules/architects/data/architect_review_service.dart`
  compares the expected path without a prefix restriction. Both support the new
  prefix unchanged; no Office reader or app changelog edit is required here.
- Admin SDK/IAM bypass rules: any future privileged evidence writer must obey the
  same lease transaction protocol and never attach a deleting lease. Default-bucket
  configuration must match the Flutter Firebase Storage bucket. Multi-bucket
  sweeping is not implemented. Storage soft-delete/version retention and legal
  holds remain bucket policy; this job does not purge retained object versions.
- Forward migration is additive and needs no backfill. Rollback the client first;
  retain ledger/rules/tombstone sweeping until all leased attempts have settled.
  Never roll back to a rule that permits attaching leased paths without a lease.

## Verification

- Completed locally on 2026-09-04: TypeScript build; five cleanup unit tests;
  isolated Firestore/Storage emulator test (all assertions passed); scoped Flutter
  analyzer (`No issues found`); Dart formatter; `git diff --check`.
- Emulator runtime: installed Homebrew Java 21, explicitly selected for this run.
  Java 17 is insufficient for the installed firebase-tools version. Existing
  unrelated root-rule lint warnings remain; expected permission denials exercise
  negative test cases. The full combined emulator suite remains parent-owned.
- Unit: `backend/firebase/functions/src/__tests__/designer_kyc_upload_cleanup.test.ts`
- Emulator: `backend/firebase/rules-tests/designer-kyc-cleanup.test.js`
- Build before emulator execution: `npm --prefix backend/firebase/functions run build`.
- Isolated emulator command from `backend/firebase/rules-tests`:
  `./node_modules/.bin/firebase emulators:exec --config ../../../firebase.rules-test.json --project demo-get-estimates --only firestore,storage "node designer-kyc-cleanup.test.js"`.
- Parent should append the new test file to its combined emulator invocation.
  The full pre-existing suite was deliberately not run in this slice.
- Firestore emulator does not validate production composite-index availability.
  In-flight GCS resumable finalization is simulated via an Admin upload after
  cleanup; a device/network interruption QA pass remains appropriate.

## Suggested Parent Changelog Entry

For `changelogs/fabricator/2026-09-04.md` and `changelogs/2026-09-04.md`:

- Summary: Interrupted new Designer verification uploads can be reclaimed safely
  without deleting submitted or previously reviewed evidence.
- End-User Impact: Submitted documents remain protected; abandoned new uploads
  become eligible for server cleanup after 24 hours. No legacy evidence is removed.
- Apps Affected: Fabricator app; shared Firebase backend.
- What Changed: Durable upload leases, atomic submission attachment, bounded
  scheduled cleanup, generation-safe retries, and late-upload tombstones.
- Technical Notes: Additive opt-in namespace; no legacy migration; repository-only
  data-layer change; Codebase Memory tools unavailable in this session.
- Verification: Parent to include final unit/emulator results and scoped analyzer.
- Follow-Up: Combined regression QA, scoped rollout, account-deletion integration,
  and tombstone backlog/cost monitoring. Not deployed in this slice.

Changelogs were intentionally left to the parent to avoid concurrent entry edits.

## Platform References

- [Firestore atomic operations and getAfter](https://firebase.google.com/docs/firestore/manage-data/transactions)
- [Cloud Storage generation preconditions](https://docs.cloud.google.com/storage/docs/request-preconditions)
