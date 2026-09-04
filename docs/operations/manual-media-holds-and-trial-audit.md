# Manual Media Holds and Historical Trial Audit

## Policy and Status

Retain **ALL published Designer media** for manual review, including originals,
derivatives, thumbnails, purchaser-linked media, and media from hidden or inactive
publications. Do not narrow retention to paid/purchased products. This tool does
not delete, release, move, unpublish, or make media publicly accessible.

`reviewed_retained` acknowledges that an operator reviewed the retained inventory.
It is NOT permission to delete media or a resolution that removes the hold.
The parent hold's `status: manual_review`, policy, preserved prefixes, and all
product snapshots remain untouched. The deletion worker must continue honoring
the existence of the hold, including after review. Never delete the hold document.

2026-09-04 production reads: **zero hold documents**; one historical subscription
anchor mismatch. No production writes were performed. These observations are
point-in-time, not proof of deletion-worker rollout or complete Storage coverage.
No commit, deployment, entitlement change, or media operation was performed.

## Authentication Boundary

These are trusted, local operator CLIs, NOT callable functions or client APIs.
Use the existing secure Google Application Default Credentials (ADC). Do not
export keys, print tokens, supply personal data in command arguments, or paste
raw SDK errors into tickets. The tools authenticate ADC before reads and pin the
project to `get-estimates-pk`. Emulator/host overrides are rejected. No role,
operator UID, Firebase ID token, or caller-provided admin claim is accepted.

**Google IAM is the authorization boundary.** Admin SDK bypasses Firestore
Security Rules; being an app admin/CTO is not itself authority to run this tool.
Operators must already have approved IAM access. Read-only operators need
Firestore reads/listing; trial audit additionally needs Firebase Auth user reads.
Executing review additionally needs Firestore entity create/update and transaction
permissions. Storage access, Auth mutation, and subscription updates are not
needed. Provision/review least-privilege credentials through the existing security
process; these scripts do not provision IAM or deploy anything.

The root rules currently explicitly deny client access to holds and descendants.
This task did not deploy or verify deployed rules. IAM can be broader than the
tool's two-document write surface; the script is not a sandbox for an IAM holder.
Audit receipts identify the operation, not a claimed human identity. Correlate
with the approved operator session/change ticket and Google Cloud audit logs
(ensure applicable Data Access logging is enabled through the normal process).
Do not treat `authenticationBoundary` as an authenticated actor identifier.

## Exact Commands

Run in the requested checkout; the existing dependencies and ADC are sufficient:

```sh
cd /Volumes/ExternalDisk/Development/Get-Estimates-main-sync-20260902/backend/firebase/functions
node --test tools/manual-operator-tools.test.js
node tools/manual-media-holds.js --project get-estimates-pk
node tools/audit-trial-anchor.js --project get-estimates-pk --id-hash a2594b3bb9fc
```

To audit all subscription anchors (read-only, including missing/invalid anchors):

```sh
node tools/audit-trial-anchor.js --project get-estimates-pk
```

The trial tool does not accept `--execute` and never records audit data in the
subscription document or its events. This runbook is the manual-review audit.
Do not execute `reconcile-professional-history.js --execute` for this task: that
script has unrelated draft-recovery writes.

## Review Procedure

1. Run the list command. It returns only hashed identifiers, counts, opaque
   revisions, and controlled outcome labels. Zero holds means there is nothing to
   review: do not create a synthetic production hold for testing.
2. Review the inventory and retained media in the approved private operator
   console/workflow. Use restricted access; never share UIDs, product snapshots,
   storage paths, signed URLs, or actual creation dates in terminal output or
   tickets. The CLI hashes IDs to select a hold without exposing its owner.
   The list is not a media viewer and does not attest that every blob exists.
3. Verify all published products and referenced derivatives are retained,
   including inactive/hidden products and assets outside the three known roots.
   The current writer preserves `architect_designs`, `architect_portfolio`, and
   `architect_projects` roots. The CLI checks these prefixes, the retention
   policy/status, and nonempty inventory. It cannot prove external-path coverage.
   Escalate incomplete coverage; never delete/release media to resolve it.
4. Take the exact `holdHash` and `revision` from the list. Generate a fresh UUID
   for this review, retaining it with the restricted change ticket. Use placeholders
   below only after replacing their values with the sanitized list output.

```sh
HOLD_HASH='<64-character holdHash>'
REVISION='<64-character revision>'
OPERATION_ID="$(node -p 'require("node:crypto").randomUUID()')"
node tools/manual-media-holds.js --project get-estimates-pk --action review \
  --hold-hash "$HOLD_HASH" --expected-revision "$REVISION" \
  --operation-id "$OPERATION_ID"
```

5. Confirm the preview says `would_record_reviewed_retained`. Only after actual
   manual review, execute the same command with the explicit flag:

```sh
node tools/manual-media-holds.js --project get-estimates-pk --action review \
  --hold-hash "$HOLD_HASH" --expected-revision "$REVISION" \
  --operation-id "$OPERATION_ID" --execute
node tools/manual-media-holds.js --project get-estimates-pk
```

No execute review was run during implementation because production has no holds.
Review commands default to dry run; `--dry-run` is also accepted. Unknown flags,
release/delete actions, execute-on-list, and conflicting mode flags fail closed.

## Versioning and Retries

- The revision hashes the parent Firestore update time at nanosecond precision,
  retained parent fields, and every product's ID/update time. Legacy holds do not
  need an existing numeric revision or schema migration.
- Execute re-reads the parent, full product query, and receipt in one Firestore
  transaction. It atomically creates
  `account_deletion_media_holds/{owner}/operator_reviews/{operationHash}` and updates
  only the parent's `operatorReview` field. Receipt fields: outcome, policy,
  operation hash, base/content revisions, server review timestamp, boundary label,
  and tool version. No raw media, personal fields, or free-text notes are added.
- A concurrent parent/inventory change causes transaction retry or stale-revision
  rejection. List and inspect again before issuing a new operation. Listing and
  dry-run reads are previews, not a lock; execute is authoritative.
- After an uncertain response, retry the **identical** command and UUID. A committed
  review returns `already_reviewed_retained` without another write. A different
  revision or changed inventory on the same UUID fails with `operation_conflict`.
  If another review superseded it, inspect the receipt/current inventory privately.
- Re-inventory makes a previous acknowledgement display
  `review_required_inventory_changed`. Review again with a fresh revision and UUID;
  retention continues throughout. Receipts are not edited by this tool.
- Permission, malformed inventory, SDK errors, and stale state exit nonzero.
  Error output is deliberately generic/sanitized. Diagnose credentials privately;
  do not broaden permissions or expose SDK messages as a workaround.
- Holds are paginated in batches of 100. A hold's full inventory is read together
  for a coherent transaction fingerprint. Very large inventories may hit transaction
  limits; stop and escalate. Never split review into unversioned partial writes.

## Historical Finding

Audit target: pseudonymous reconciler hash `a2594b3bb9fc` (not a UID).
ADC reads of the subscription, its initialization event, current `users` record,
and Firebase Auth record establish:

| Evidence | Observation |
| --- | --- |
| `trialAnchorSource` | `users.createdAt` |
| `trialAnchorAt` vs Auth creation | +1.134 seconds |
| Correct trial-start field | `trialStartedAt`, exactly equal to anchor |
| Incorrect alternative field | `trialStartsAt` absent |
| Trial end | 91 days after stored trial start |
| Subscription record creation | +3.905 seconds after Auth creation |
| Initialization event | One; stored start and end exactly match subscription |
| Event provenance | Legacy automatic seed from `users.createdAt` |
| Current user-document creation field | +5638.948 seconds after Auth creation; no longer equal to anchor |

The reconciler requires an absolute anchor/Auth difference **less than 1000 ms**;
1134 ms therefore legitimately trips its current check. The legacy initializer
read `userData.createdAt` and wrote `trialAnchorSource: users.createdAt`.
Commit `37c09e54` changed new-record initialization to Firebase Auth creation time.
Existing-record early return leaves historical anchors unchanged. The audited
record predates that hardening change.

**Cause supported by the evidence:** legacy user-document anchoring, not a
`trialStartsAt`/`trialStartedAt` field-name discrepancy or an entitlement repair
requirement. The event and anchor agree; the Auth anchor is 1.134 seconds earlier.
The later current user timestamp suggests subsequent user-record rewrite/recreation;
the exact actor and reason cannot be established from these records alone. Do not
claim tampering or overwrite the subscription using today's `users.createdAt`.

Disposition: manual review documented, entitlement unchanged. No automatic
correction, trial extension/shortening, event rewrite, or production audit write.

## Verification and Session Record

No direct end-user change. Internal tools make retention acknowledgement safer
and historical audit repeatable. App code and existing shared files were not edited.

Verification result: **17/17 pure Node tests passed**; both tool syntax checks
passed. Pure Node tests cover ADC failure, explicit ADC selection, project/emulator
boundary, mocked IAM read/write denial, no-write previews, exact version checking,
inventory changes, retries, competing reviews, retention invariants, and trial
field/tolerance comparisons. These are boundary/transaction-contract tests, **not**
an IAM policy audit. The combined Firebase emulator suite also exercised the
actual review transaction: dry-run performs no writes, execution is idempotent,
changed inventories are rejected, and published media remains present. Production
review writes were not performed because no real holds currently require review.
Production read-only commands above succeeded.

The shared daily changelog and schema documentation cover the additive operator
metadata and coordinated rollout. Codebase Memory tools were not available;
targeted source and Git history inspection were used without making exhaustive
repository-coverage claims.
