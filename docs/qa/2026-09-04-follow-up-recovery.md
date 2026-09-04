# September 4 Follow-Up Recovery QA

## Confirmed Policy

Retain all published Designer media after account deletion for manual review.
There is no automatic expiry or automatic release. Canonical publications and
existing purchaser references are preserved. Private account/KYC cleanup remains
separate. Where historical products may reference portfolio/project folders,
those folders are conservatively held too, including potentially unpublished
assets pending manual inspection.

## Implementation

- A server-only deletion inventory records canonical publication snapshots
  before private cleanup. Inventory failure stops deletion; a previous hold
  continues to protect media on retry.
- Designer public completion uses the current saved name and city, independently
  of Office approval, rather than relying only on a stale workspace boolean.
- Workspace conflicts offer explicit device/cloud choices, revision checks,
  device-version backup and a single cached recovery envelope. They do not merge
  concurrent edits automatically.
- Historical reconciliation has an explicit dry-run/execute boundary, refuses
  ambiguous ownership and never approves payment or changes trial entitlement.

## Live Read-Only Audit

The September 4 scan found no Designer publications requiring owner-link repair
and no existing Fabricator payment requests requiring proof reconciliation.
One subscription was scanned and its trial anchor requires manual review. No
production records were changed by this scan. No financial approval is implied.

## Verification

- Backend unit tests: 11 passed, including retention pagination, unchanged
  canonical products, retry protection and inventory-failure handling.
- Recovery Cubit tests: 3 passed, including both choices, revision conflict and
  disposal during loading.
- Fabricator Flutter analysis: no issues.
- Initial complete Firebase emulator run: five scripts passed, including actual
  deletion with published Storage media retained and private KYC media removed.
- Final full Fabricator/Designer suite: 206 passed. Final rerun of all five
  Firebase emulator scripts passed, including guest/owner/other/Admin denial
  for the hold and its nested publication inventory. `git diff --check` passed.

## Completion Update

The subsequent implementation and production rollout supersede the outstanding
items below. See [the completion receipt](2026-09-04-completion-rollout.md).
Restart-durable Designer uploads, lease-based orphan KYC cleanup, retention-review
tools and account-deletion claim integration are implemented. The legacy trial
timestamp difference was investigated without changing entitlement. Published
media remains held for manual review, never automatically released.

## Outstanding At This Earlier Checkpoint

- Deploy these follow-up Functions/rules and rerun the public-profile backfill.
- Finish restart-durable Designer project asset staging and orphan KYC cleanup.
- Provide an operator workflow for reviewing/releasing media holds and the one
  historical trial mismatch. This change deliberately does not automate those decisions.
- Distribute refreshed mobile builds and perform physical-device/multi-device,
  interrupted-upload and performance acceptance. Tests are not device certification.

The earlier deployment receipt and its passing counts do not cover this patch.
