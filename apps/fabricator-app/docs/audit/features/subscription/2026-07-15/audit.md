# Fabricator Subscription End-to-End Audit

Date: 2026-07-15
Audit ID: FAB-AUDIT-2026-07-15-011
Feature Scope: Fabricator app, Office Suite, Cloud Functions, Firestore, and Storage

## Status

Overall status: **Red - release blocked**

The recovered subscription implementation is present and the Fabricator app now follows the intended Cubit, use-case, repository, and local-cache structure. The remaining blockers are backend authority and lifecycle correctness rather than missing UI.

## Working Coverage

- Monthly and yearly Silver, Gold, and Platinum plan presentation is present.
- Fabricators can select a plan, preview a payment proof, submit it, and receive loading, success, or failure feedback.
- Fabricator subscription reads use a Cubit, domain use cases, repository contract, remote data source, and local snapshot source.
- Office Suite has separate overview, proof-review, and subscription-management screens.
- Firestore reply authorization checks trial, active, canceled-through-period-end, and grace timestamps.
- Cloud Functions can create the initial trial record from `users/{uid}.createdAt` and mirror entitlement data.

## Release-Blocking Findings

### 1. Owners can create their own paid entitlement document

`firestore.rules` permits a Fabricator to create `fabricator_subscriptions/{uid}` when `ownerUid` matches. The create rule does not constrain `status`, `currentPeriodEndAt`, or plan fields. A modified client can therefore create an `active` subscription with a future period end and satisfy `fabricatorReplyEntitled()` without an approved payment.

Required action: deny owner-created subscription documents and make creation server-owned through the existing callable or an Admin SDK trigger.

### 2. Trial, renewal, grace, and revocation transitions are not scheduled

No scheduled subscription lifecycle function exists. Expired paid records are not moved to `grace_period`, and grace records are not revoked automatically. Because the reply rule is timestamp-aware, paid reply access currently stops at `currentPeriodEndAt` instead of honoring the promised three-day grace unless an operator manually changes the record.

Required action: add an idempotent scheduled lifecycle processor and test trial expiry, paid expiry, grace expiry, cancel-at-period-end, and manual extension.

### 3. Payment approval is client-authoritative and non-idempotent

Office Suite approves payment by writing Firestore directly from the screen. It calculates dates on the client, reads the subscription outside the transaction, does not validate that the request is still submitted, and permits approve/reject actions after prior review. Concurrent or repeated review can race or extend a cycle incorrectly.

Required action: move approval and rejection to CTO/Superadmin-only callable functions with transaction-time request validation, plan catalog validation, server timestamps, idempotency, and audit events.

### 4. Payment-request owners can rewrite review fields

The owner update rule only preserves `ownerUid` and `fabricatorId`; it does not restrict changed keys. A client can alter status, reviewer fields, amount, plan, or decision metadata and corrupt the office review queue.

Required action: constrain owner resubmission to proof fields, payer name, selected plan fields validated against the catalog, and a server-defined submitted state.

## High-Priority Findings

### 5. Approval can succeed before the UI reports a failure

The Office approval transaction writes the subscription and request first, then separately adds an event under `fabricator_subscriptions/{uid}/events`. No nested event rule exists for the client write. The activation can commit and the event write can fail afterward, leaving the operator with an error despite a successful activation.

### 6. Office access is broader than the product decision

Firestore uses `isAdminOrSupport()` and Storage uses the broad office-staff helper for subscription records and proof images. The agreed initial management roles are CTO and Superadmin. Proof screenshots and lifecycle controls should use one explicit subscription-management role helper.

### 7. Office Suite remains outside the required architecture

The Office subscription screens instantiate `FirebaseFirestore` and execute queries, transactions, and business rules directly. The Fabricator side has been migrated, but Office still needs repository contracts, remote/local sources, use cases, and Cubit or Bloc orchestration.

## Reliability Findings

- The Fabricator repository suppresses remote stream errors before its error mapper, so stale cached content can remain visible without an actionable failure state.
- The plans page does not visibly render `state.error`, allowing an empty catalog and enabled action to look like a valid response.
- Subscription and payment configuration, including payment destination data and proof URLs, is cached in plain `SharedPreferences`.
- Month addition uses rollover date construction; dates such as January 31 can drift into March.
- Backfill reads only the first limited role-query batches and has no cursor, so it is not a complete all-user migration.
- A successful Storage upload followed by a failed Firestore write leaves an orphaned proof object.

## Architecture Assessment

| Surface | Assessment |
| --- | --- |
| Fabricator presentation | Cubit-based and aligned |
| Fabricator domain | Use cases and repository contract present |
| Fabricator data | Remote and local sources present; error and storage hardening needed |
| Office Suite | Widget-driven; migration still required |
| Backend lifecycle | Incomplete |
| Firestore authorization | Release-blocking owner escalation exists |
| Storage authorization | Functional but broader than intended |

## Verification

- `flutter analyze` passed for the full Fabricator app.
- `flutter analyze` passed for the full Homeowner app after stale profile and shell fixtures were aligned.
- Office Suite `flutter analyze` passed earlier in this audit session before generated desktop artifacts were removed.
- Website production build passed and generated its SEO snapshots.
- Shared Functions TypeScript build passed.
- Focused Fabricator and Homeowner tests were run after fixture repair; results are recorded in the 2026-07-15 changelogs.

## Release Gate

Do not enable paid reply enforcement in production until findings 1 through 4 are fixed and covered by Firebase emulator tests. UI polishing, bidding limits, estimate limits, and Homeowner paid plans can remain follow-up work.

## Evidence

- `firestore.rules`
- `storage.rules`
- `backend/firebase/functions/src/fabricator_subscription.ts`
- `apps/fabricator-app/lib/features/subscription/`
- `apps/office_suite/lib/modules/subscriptions/`
