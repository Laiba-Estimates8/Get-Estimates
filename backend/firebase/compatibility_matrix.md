# Shared Firebase Compatibility Matrix

## Current Shared Backend Versions

| Contract Area | Version | Notes |
| --- | --- | --- |
| `schema_version` | `2026.08.29.2` | Adds role-scoped Homeowner, Fabricator, and Designer review OTP identities without changing normal delivery |
| `firestore_rules_version` | `2026.08.29.2` | Keeps the derived inspiration feed server-only and allows authenticated story-feed reads |
| `firestore_indexes_version` | `2026.08.29.1` | Adds the inspiration feed status/update ordering index |
| `storage_policy_version` | `2026.07.15.1` | Adds owner-managed image/video story uploads with content-type and size limits |

## App Compatibility Guidance

### November 10 Office invoice revisions

- Release `editOfficeInvoice` before the updated Office Suite web form. Earlier clients can still read and pay invoices. Existing Firestore permissions and indexes cover the new revision events.

### November 9 Office invoice milestones

- Deploy the revised issuance and payment callables before the Office Suite milestone UI. Older clients can still read and pay invoices because schedule allocation happens on the server. The updated client can configure milestone percentages and display the schedule and payment PDFs.
- Existing invoices retain their terms and numbers. No Firestore rule, index, or Storage change is required.

### November 8 Office invoice workflow revision (Deployed)

- Deploy the updated Office invoice issuance and payment callables, `recordOfficeInvoiceResponse`, and root Firestore rules before the revised Office Suite client.
- Legacy clients can read existing and new invoices and Finance Ledger entries. The revised UI hides manual edit actions for linked invoice receipts.
- Only the revised client can attach or open a quotation PDF. The updated issuance callable and Firestore rules are required for this feature; older invoices remain readable.
- The release requires no Storage policy changes or composite indexes. Existing invoices and payment records need no migration.

### November 7 Office Invoice Contract v1 (Deployed)

- New Office Suite invoice clients require `issueOfficeInvoice`, `recordOfficeInvoicePayment`, `voidOfficeInvoice` in `us-central1` and the root invoice Firestore rules before release.
- Existing apps and old Office clients remain compatible; no existing collection contract is changed.
- No composite index or Storage policy change. Financial writes require online transactions; cached register reads remain available in the current client session.
- Contract-specific schema/template versions are `1` / `homeowner-v1`; see [invoice contract](office-invoices.md). Existing shared version rows above describe other contract areas and are unchanged.

### October 9 Layout Rules Deployed; Automatic Generator Pending

- New Homeowner Architecture entry depends on the new root Firestore and Storage
  rules for `layout_plan_requests` and `layout_plans`. Both were deployed and read back on October 9; the app release is pending.
- Existing Homeowner, Fabricator, Website and Office routes are unchanged; these
  collections and paths are additive. No new composite indexes are needed.
- New app builds call the App Check protected concept function for pending
  requests; a Firestore create trigger covers new submissions if the app closes.
- The deterministic PDF generator uses Admin SDK with existing private rules; no
  new client write permissions or indexes are required.
- Local/emulator verification does not establish physical-device or live readiness.

### Pending September 10 Rollout

- Deploy store verification/recovery functions and root rules before dependent client releases. Deploy `withdrawCatalogListing` before the updated Admin withdrawal client.
- New and old Fabricator clients retain strict receipt ownership validation. A missing legacy `initiatingUid` hint is accepted, but an explicit mismatch or a previously unowned/unbound receipt is rejected.
- Office clients must use the CTO/Admin/Super Admin user-management policy; old HR/Operations administrative writes will be denied after the rules rollout.
- Fabricator/Designer do not gain buyer-project creation. Homeowner creation and professional bidding contracts are unchanged.
- Run the read-only canonical KYC inventory with authorized production credentials and review evidence for flagged users before enabling stricter public projections. Never manufacture approved KYC from legacy profile flags.
- Real store sandbox purchase/restore, webhook delivery, push and physical camera/media checks remain rollout QA; passing emulator tests is not a substitute.

| App | Current Backend Posture | Mirror Files | Minimum Notes |
| --- | --- | --- | --- |
| `homeowner-app` | consumer and publisher of shared stories plus shared identity, bids, support, notifications, gallery, saved estimates | none | paginated home carousel requires inspiration feed contract `2026.08.29.1`; review login uses the role-scoped OTP contract `2026.08.29.2` |
| `fabricator-app` | consumer and publisher of shared stories plus shared identity, bids, support, notifications, gallery, fabricator verification, saved estimates | none | paginated home carousel requires inspiration feed contract `2026.08.29.1`; Fabricator and Designer review logins use distinct role-scoped identities from contract `2026.08.29.2` |
| `office_suite` | consumer of shared identity plus office operations collections | none | monthly reports use `users.email`; browser extension `2.0.35` writes documented late-arrival fine fields; root-only backend governance |
| `admin-panel` | elevated operator for catalog, support, moderation, social planner, and oversight flows | none currently | root backend review required for any shared rule or index change |
| `website` | consumer of shared public catalog, support entry, newsletter/contact flows, and auth bootstrap | none currently | root backend review required for any shared rule or index change |

## Compatibility Rules

- no console-only schema, rule, or index changes are valid
- every shared backend change must update:
  - root deploy file
  - `backend/firebase/` documentation
  - changelogs
- breaking contract changes must explicitly document:
  - affected apps
  - minimum compatible app version or branch expectation
  - migration window
  - whether dual-read or dual-write is required

## Local App Bootstrap Compatibility

These remain app-specific and are not version-locked to the shared schema document:

- `firebase_options.dart`
- Android `google-services.json`
- iOS `GoogleService-Info.plist`
- app-local web environment bootstrap
- package ids, bundle ids, and platform capabilities


## 2026-09-18 - WhatsApp bot v2 and operation recovery (staged rollout)

The shared bot contract adds private state/operation documents under existing server-only support_message_operations. Operation states are prepared, delivery_started, needs_review and complete. Private wa_maintenance_cursor stores bounded recovery pagination. Existing support_threads gain botFlowVersion, botService, botRequestSummary, botNeedsAttention, botOperationStatus, assignmentStatus, assignmentError, handoffReason and supportRating. Recovery audit notes use the existing internal_notes subcollection.

A 15-minute scheduled function flags interrupted or failed sends older than two minutes without resending. The role-authorized reviewWhatChimpBotOperation callable records a staff-reviewed accepted/not_sent outcome and an audit note. Completed operation message bodies, decisions, tokens and review notes are redacted after 30 days; minimal deduplication tombstones remain, unresolved operations remain intact, and conversation/attachment retention is unchanged. The job processes 200 records per invocation with a durable cursor.

Office Suite provider assignment/resolve/reopen actions mirror their successful outcome into shared thread ownership/status. Direct changes in the WhatChimp dashboard still require provider-event integration and are not automatically synchronized by this patch. No rules, indexes or Storage policy changes; existing root rules deny client access to control and destination records. See migrations/2026-09-18-001-whatchimp-bot-v2.md.

### Estimation inquiry candidate (not deployed)
Existing lead readers retain legacy status fields. Office Suite inquiry panel additionally consumes inquiryStage, preferredTime, visitAt, providerAssignedTo and referencePhotos. Deploy updateWhatChimpLead before publishing the panel. Automatic Meta form import and authenticated provider callbacks are not yet connected; the Worker gate remains version 1.
