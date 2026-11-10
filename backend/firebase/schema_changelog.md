# Shared Firebase Schema Changelog

## 2026-11-10 - Office invoice revisions

- Added immutable `edited` events with the revision, reason and previous and revised invoice details. Existing records keep their original invoice number and event history.

## 2026-11-09 - Office invoice milestones

- Added optional milestone schedules with custom percentages and immutable payment receipts. The existing payment plan field remains compatible with earlier invoices. See the [invoice contract](office-invoices.md).

## 2026-11-08 - Office invoice workflow revision

- Added optional work categories and audited customer responses to Office invoices.
- Added optional immutable quotation PDF attachments and fixed company issuer and bank snapshots on new invoices.
- Added server-owned Finance Ledger receipts for newly recorded invoice payments. The transaction ties each receipt to its invoice and payment event.
- Existing invoice identifiers, data and payment events are retained. See [invoice contract](office-invoices.md) for rollout order.

## 2026-11-07 - Office Suite invoices (deployed)

- Added `office_invoices`, immutable `events`, and the server-only `office_invoice_counters/global` sequence.
- Issuance, payment and cancellation use authorized transactional callables; clients cannot modify invoice numbers or financial snapshots.
- Additive Office-only access; no Storage changes or composite indexes. See [invoice contract](office-invoices.md) and migration `2026-11-07-001-office-invoices.md`.

## 2026-10-09 - Automatic Homeowner Layout Concepts

- Added an idempotent Cloud Function callable and Firestore create trigger that
  generate one preliminary concept PDF per floor and publish an immutable version.
- Existing owner-only reads and private Storage paths remain in force; the
  generator uses Admin SDK and does not broaden client permissions.
- Concepts are rule-based and labeled preliminary; they require professional
  verification and are not construction drawings.

## 2026-10-09 - Homeowner Layout Planning (Rules Deployed)

- Added owner-private `layout_plan_requests` with validated briefs and immutable
  delivered versions and homeowner responses. Requests use stable IDs for retry.
- Added private JPEG/PNG references and immutable staff-delivered PDFs under
  `layout_plans/{uid}/{requestId}` with explicit file-size limits.
- Homeowners may accept or request revisions only for the current delivered
  version through an atomic response/parent update. Staff prepares actual plans.
- Root rules must be deployed before releasing the new Homeowner feature; no
  new composite indexes, Cloud Functions, CORS or Hosting configuration required.
- Contract: [layout-plans.md](layout-plans.md).

## 2026-09-10 - Role Policy And Store Recovery (Not Deployed)

- Office user administration and password management now require active CTO/Admin/Super Admin, superseding the September 8 HR grant for these operations. Root user writes no longer inherit email/UID bypasses.
- Added server-only `store_notification_recovery` and the hourly `recoverFabricatorStoreNotifications` function; unresolved signed store events are retained and retried rather than silently discarded.
- Legacy clients may omit the initiating UID hint; supplied mismatches remain denied and verified store ownership remains mandatory.
- Project posting remains Homeowner-only by owner decision. Fabricator summaries no longer expose that action; bidding, saving and sharing are unchanged.
- Added read-only `tools/audit-professional-kyc.js`; it identifies legacy approval/canonical-KYC gaps without changing users or evidence.
- Production access is blocked by expired Firebase CLI credentials. No production migration, deployment or store export performed.

## 2026-09-11 - Admin Gauge & Weight Calculator (Rules Deployed)

- Added private gauge calculator master data and immutable calculation snapshots, restricted to the existing admin/support authority.
- Gauges, product types, materials and rate overrides use stable references; saved estimates preserve the values used at calculation time.
- Root Firestore rules deployed with explicit user approval on 2026-09-11; initialized master data loads in the authenticated localhost calculator. Admin Hosting remains unpublished for this feature. No indexes, Storage, functions or other app migrations are required.
- See [data contract and rollout](gauge-calculator.md).

## 2026-09-08 - Office Suite Direct Password Change

- Added a recently authenticated callable for active staff passwords, available to Super Admin, CTO, and HR.
- Added server-only `office_security_audit` records with actor/target identities and status; credentials are excluded.
- Root Firestore rules explicitly deny client access; existing indexes, Storage policy and Firebase routing need no changes.
- See [contract and rollout](office_password_change.md).
- Hosting and root rules are deployed. The HR permission update is deployed to the callable and Office Suite Hosting; unauthenticated requests correctly return HTTP 401. The earlier IAM blocker was resolved externally. No production password was changed during testing.

## 2026-09-08 - Admin Estimate Customer Publication

- Registered-homeowner saves atomically publish an owner-scoped saved_estimates snapshot with source admin_instant_estimate, stable design/document IDs, item details and original total.
- Admin records retain customerSavedEstimateId and published status; walk-in drafts stay private.
- Existing root rules cover this contract; no index, Storage or function deployment. Updated homeowner detail route required.
- Only Tahoor Zia's verified EA7ABF2A draft was repaired; customer discovery query confirmed its PKR 1,629,750 snapshot.
- See admin-instant-estimation.md for compatibility and rollout.

## 2026-09-04 - Opt-In Designer KYC Orphan Cleanup (Not Deployed)

- Added `designer_kyc_upload_leases`, a separate leased Storage prefix, atomic
  verification attachment, and two cleanup query indexes.
- Scheduled cleanup claims expired unattached leases before generation-matched
  deletion; permanent tombstones catch late uploads. Legacy/untracked objects and
  all attached/reviewed evidence remain untouched.
- See [contract and parent integration notes](designer_kyc_upload_leases.md).

## 2026-09-04 - Published Media Manual Hold

- Confirmed owner policy: retain all published Designer media after account deletion for manual review.
- Added server-only publication inventories before private cleanup, conservative legacy media-root preservation and retry-safe holds. Canonical products and purchaser references remain unchanged.
- Derived public Designer completion from saved name/city without changing Office approval.
- These follow-up changes require deployment; the earlier deployment receipt does not cover them.

## 2026-09-04 - Professional Workflow Integrity And Regression QA

- Made Designer public profiles server-owned and added approved account status to public reads and the directory composite index.
- Added project revision contracts, atomic nested identity writes, immutable pending/approved KYC evidence and reviewed revision/path metadata.
- Retained current/legacy source drafts with deterministic canonical publication links and denied owner edits/deletes after publication.
- Locked conversation participant identities and inquiry parent deletion; restricted professional replies by account approval.
- Removed client entitlement writes; anchored new trials to Firebase Auth creation time and revalidated payment proof during approval.
- Made Designer credentials and Fabricator payment proofs create-only, with payment owner/operation metadata and post-submission delete restrictions.
- Expanded private Designer account-deletion coverage while preserving published/paid media pending retention policy.
- Added baseline and four focused emulator regression scripts, including real Admin publishing, compiled Functions and migration dry-run execution.
- Production backend/web deployment and profile migration completed on September 4. Root rules match the live releases, the new index is READY, and 13 affected Functions are ACTIVE. The previous directory index is retained for rollback safety. Updated mobile builds still need distribution; see the September 4 QA/deployment reports for remaining acceptance and recovery work.

## 2026-09-03 - Professional Discovery, Profile And Messaging Repair

- Added safe contact-email and Designer workspace owner-write fields, without unlocking authentication email, approval, or entitlement data.
- Fixed dual-role Homeowner marketplace authorization and validated minimum bid-project shape and expiry.
- Fixed atomic first-message authorization for Fabricator public contact threads.
- Added Designer public-status projection triggers and restricted-account checks for Fabricator visibility; status writes use current transactional reads.
- Added an explicit-execution profile backfill tool. Existing collection IDs, inquiry history, public URLs, indexes and Storage paths are preserved.
- Local rules and unit tests passed; this repair has not been deployed.

## 2026-09-03 - Verified Carousel Thumbnails

- Added server-controlled thumbnail readiness metadata to `inspiration_feed`.
- Added role-specific readiness indexes and the public-read/server-write-only
  `carousel_thumbnails/v1/` derivative prefix. Private drafts remain denied.
- Carousel DTO version 3 exposes thumbnails only, never original-image fallbacks.
- Existing gallery, product, and Admin publishing contracts remain unchanged.

This file tracks forward-only shared backend contract changes.

## Versioning Rule

Record a new entry whenever one or more of these change:

- Firestore schema contract
- Firestore rules
- Firestore indexes
- Storage policy
- hosting-backed backend contract that changes app/backend behavior

## 2026-09-01 - Numberless Office Suite WhatsApp Operations

- `schema_version`: `2026.09.01.2`
- `firestore_rules_version`: `2026.09.01.2`
- Firestore indexes and Storage policy unchanged

What changed:

- made thread identity, rather than a customer phone value, the complete Office
  Suite boundary for WhatsApp operations
- added assignment and human/AI handling state, unread state, labels, private
  note history, follow-up scheduling, and service-window timestamps
- added a support-readable, admin-managed approved-template registry
- enforced the known 24-hour service window and template approval again in the
  Firebase callable before direct delivery

Why:

- support staff can operate WhatsApp conversations without seeing, searching,
  entering, or transmitting customer phone numbers from Office Suite
- direct replies remain opt-in and preserve the current WhatChimp connection
  while adding policy-safe Office Suite controls

## 2026-09-01 - WhatChimp Conversation Mirror

- `schema_version`: `2026.09.01.3`
- Firestore rules, indexes, and Storage policy unchanged

What changed:

- added a signed Firebase HTTP ingress for verified WhatChimp webhook events
- added opaque `whatchimp_{contactKey}` support threads with deterministic
  inbound and bot-message records
- reused server-only support operation records for retry idempotency

Why:

- new customer WhatsApp messages and bot replies must appear in the Office
  Suite WhatsApp queue without exposing customer phone numbers

## 2026-08-29 - Paginated Inspiration Feed

- `schema_version`: `2026.08.29.1`
- `firestore_rules_version`: `2026.08.29.1`
- `firestore_indexes_version`: `2026.08.29.1`
- Storage policy unchanged

What changed:

- added the server-owned `inspiration_feed` projection with lightweight card
  metadata, thumbnail dimensions, stable ordering, and gallery-over-product
  deduplication
- added source write triggers, an idempotent admin backfill, and the
  `listInspirationFeed` callable with complete filtering, opaque cursors, and
  exact surface totals
- kept direct feed access closed; released clients continue using the existing
  public source collections

Why:

- home carousels can load ten cards at a time without hydrating the full catalog
- both gallery experiences can limit mounted image cards and avoid fast-fling
  request backlogs

## 2026-08-27 - Designer Canonical Identity Mirror

- `schema_version`: `2026.08.27.1`
- `firestore_rules_version`: `2026.08.27.1`
- Firestore indexes and Storage policy unchanged

What changed:

- confirmed top-level `users/{uid}.fullName`, `name`, and `city` as the
  canonical Designer identity fields
- allowed an authenticated owner with `architect` role membership to mirror
  only name, location, role label, and timestamp into the legacy
  `architectWorkspace` map
- kept role assignment and all unrelated workspace fields outside this
  owner-managed identity rule

Why:

- the shared Designer profile-completion flow must update canonical identity
  without granting clients permission to assign their own roles
- existing Designer workspace screens still read legacy identity fields during
  the incremental migration

## 2026-08-26 - Architect Verification Credential Owner Upload

- `schema_version`: `2026.08.26.2`
- `storage_rules_version`: `2026.08.26.1`
- Firestore rules and indexes unchanged

What changed:

- allowed authenticated users to upload and replace verification credentials only under their own `architects/credentials/{uid}/...` folder
- retained the 10 MB limit and PDF/image content-type restriction
- kept credential reads and deletes limited to the owner or authorized review staff

Why:

- newly authenticated Architects do not yet have a server-issued Architect role when they submit their first verification document
- requiring that role before accepting the owner-scoped credential created a circular authorization failure

## 2026-08-26 - Architect Subscription Authority

- `schema_version`: `2026.08.26.1`
- `firestore_rules_version`: `2026.08.26.1`
- Firestore indexes and Storage policy unchanged

What changed:

- added `architect_subscriptions/{architectId}` as the dedicated Architect subscription authority
- allowed Architect owners to read only their own subscription status
- restricted Architect subscription creation, lifecycle updates, and deletion to CTO and Super Admin roles

Why:

- Office Suite needs to enroll Architect accounts without reusing Fabricator subscription records
- Architect subscription identity and status fields now have explicit rule validation

## 2026-08-03 - Salary Payment Settlement Authority

- `schema_version`: `2026.08.03.1`
- `firestore_rules_version`: `2026.08.03.1`
- Firestore indexes and Storage policy unchanged

What changed:

- documented `salary_logs.paymentStatus` and optional `salary_logs.paidAt`
- restricted creation or mutation of salary settlement fields to CTO and Super Admin
- retained salary and deduction editing access for existing authorized payroll roles

Why:

- salary ledger rows must distinguish pending salary from confirmed payment
- payment confirmation is a finance-control action requiring explicit elevated authority

## 2026-07-23 - Payroll Break-Fine Override

- `schema_version`: `2026.07.23.4`
- Firestore rules, indexes, and Storage policy unchanged

What changed:

- documented optional `salary_logs.breakFine`
- defined saved break fines as the payroll-authoritative override while
  retaining attendance-derived break fines as the default
- aligned Salary Logs, payslips, downloads, and scheduled employee reports

Why:

- Super Admin, CTO, and HR need to correct every itemized payroll deduction
  from one authorized salary-editing workflow

## 2026-07-23 - Itemized Payroll Deductions

- `schema_version`: `2026.07.23.3`
- Firestore rules, indexes, and Storage policy unchanged

What changed:

- documented optional HR-approved `salary_logs.leaveFine`
- defined break fines as attendance-derived and late-arrival fines as recorded
  attendance values with an HR salary-log override
- aligned the Office Suite payslip UI and monthly emailed PDF to itemize every
  deduction source

Why:

- employees and HR need gross pay, every deduction, and net pay to reconcile
  visibly on one authentic statement

## 2026-07-23 - Monthly Employee Salary and Attendance Email

- `schema_version`: `2026.07.23.2`
- `firestore_rules_version`: `2026.07.23.1`
- Firestore indexes and Storage policy unchanged

What changed:

- added a monthly scheduled HR email function for previous-month employee
  salary and attendance PDFs
- added server-authored `monthly_employee_report_deliveries` audit records
- added HR/elevated read-only access to delivery audit status

Why:

- employees need their finalized monthly salary and attendance record delivered
  automatically to the email stored in their Office Suite profile
- HR needs an auditable delivery result without allowing clients to forge it

Related migration:

- [2026-07-23-002-monthly-employee-salary-attendance-email.md](./migrations/2026-07-23-002-monthly-employee-salary-attendance-email.md)

## 2026-07-23 - Office Attendance Late-Arrival Fine Fields

- `schema_version`: `2026.07.23.1`
- Firestore rules, indexes, and Storage policy unchanged

What changed:

- documented `lateArrivalMinutes`, `lateArrivalFineAmount`, and `lateArrivalFineReason` on `attendance/{docId}`
- documented typed `late_arrival` events within the existing `fineHistory` array
- defined the browser-extension rule as PKR 450 for a check-in after 9:15 AM

Why:

- employees and payroll reviewers need a durable explanation and amount for late-arrival fines
- late-arrival and break fines must remain independently auditable while still supporting a combined UI total

## 2026-07-15 - Shared Homeowner And Fabricator Stories

- `schema_version`: `2026.07.15.1`
- `firestore_rules_version`: `2026.07.15.1`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.15.1`

What changed:

- added shared 24-hour stories, viewer records, seen markers, reactions, private replies, and reports for authenticated homeowner and fabricator clients
- added owner-scoped image/video story media with content-type and size limits
- added hourly recursive story/media cleanup and owner notifications for replies and first reactions

Why:

- homeowners and fabricators need one cross-app status feed with Instagram-style publishing and viewing behavior
- expiry and private interaction data require server-side cleanup and least-privilege access instead of client-only hiding

Related contract and migration:

- [stories_contract.md](./stories_contract.md)
- [2026-07-15-001-shared-homeowner-fabricator-stories.md](./migrations/2026-07-15-001-shared-homeowner-fabricator-stories.md)

## 2026-07-13 - Fabricator Past Projects Start Date And Live Writes

- `schema_version`: `2026.07.13.3`
- `firestore_rules_version`: `2026.07.13.2`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.13.2`

What changed:

- added `startedOn` to the shared `fabricators/{fabricatorId}/past_projects/{projectId}` contract
- root Firestore rules now allow owner-created and owner-updated past-project documents to include `startedOn`
- the Fabricator app now writes past projects to the live shared Firestore/Storage paths instead of the seeded session-backed repository

Why:

- Fabricators need to show both project start and completion dates on profile showcase work
- selected project images should upload before the project document is saved so profile project cards can reload across app sessions

Related migration record:

- [2026-07-13-004-fabricator-past-projects-start-date-live-writes.md](./migrations/2026-07-13-004-fabricator-past-projects-start-date-live-writes.md)

## 2026-07-13 - Fabricator Profile Photo Owner Storage Path

- `schema_version`: `2026.07.13.2`
- `firestore_rules_version`: `2026.07.13.1`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.13.2`

What changed:

- root Storage rules now allow owner-managed Fabricator profile-photo uploads under `fabricators/profile_photos/{uid}/{fileName}`
- the shared Storage schema now documents the new Fabricator profile-photo path with `image/*` content-type and `10 MB` size guards

Why:

- the Fabricator profile flow needed a real backend upload path for profile-photo preview and update behavior instead of relying on a bundled placeholder avatar
- the broad manager-only `fabricators/**` fallback would have blocked a normal Fabricator from uploading their own profile image

Related migration records:

- [2026-07-13-003-fabricator-profile-photo-owner-path.md](./migrations/2026-07-13-003-fabricator-profile-photo-owner-path.md)

## 2026-07-13 - Fabricator Past Projects Owner Rules And Storage Path

- `schema_version`: `2026.07.13.1`
- `firestore_rules_version`: `2026.07.13.1`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.13.1`

What changed:

- root Firestore rules now recognize `fabricators/{fabricatorId}/past_projects/{projectId}` as a shared fabricator-owned profile showcase subcollection
- signed-in fabricators can now read, create, update, reorder, and delete only their own past-project documents under their own fabricator path
- root Storage rules now allow owner-managed image uploads under `fabricators/past_projects/{uid}/{projectId}/**` with an `image/*` content-type requirement and a `10 MB` size limit

Why:

- the new Fabricator profile `Past Projects` flow needs a real shared backend contract for owner-managed showcase content instead of staying permanently on seeded local data
- the previous shared Storage policy only exposed a broad manager-only `fabricators/**` path, which would have blocked a normal fabricator from uploading and managing profile project images

Related migration records:

- [2026-07-13-001-fabricator-profile-past-projects-flow.md](./migrations/2026-07-13-001-fabricator-profile-past-projects-flow.md)
- [2026-07-13-002-fabricator-past-projects-owner-rules.md](./migrations/2026-07-13-002-fabricator-past-projects-owner-rules.md)

## 2026-07-08 - Bid Project City Scoping For Fabricator Marketplace Access

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.1`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- `bid_projects` now carries `homeownerCity` and `homeownerCityNormalized` so homeowner marketplace posts keep the city contract on the shared project document
- the fabricator marketplace query now has a shared composite index for `bid_projects(homeownerCityNormalized, createdAt desc)`
- root Firestore rules now require direct fabricator bid-project and bid-response access to match both the shared trade taxonomy and the homeowner city

Why:

- fabricators needed to see only homeowner bid projects from their own selected city, such as `LAHORE` seeing `LAHORE` projects only
- the shared backend previously exposed city-agnostic bid-project listing access, which left city filtering entirely to the client and did not protect direct document access by city

Related migration record:

- [2026-07-08-001-bid-project-city-scoping.md](./migrations/2026-07-08-001-bid-project-city-scoping.md)

## 2026-07-08 - Fabricator Same-Phone Identity Rule Compatibility

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.2`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now recognize a signed-in fabricator through caller-owned `fabricators/{uid}` or `fabricators_verification/{uid}` documents in addition to the shared `users/{uid}` role fields

Why:

- same-phone canonical account reuse can legitimately sign a fabricator into the fabricator app on a uid whose shared `users/{uid}` role shape is still homeowner-first or otherwise not purely `fabricator`
- those sessions were then denied on fabricator bid-project list queries even though the caller already owned the fabricator profile and verification records used by the app

Related migration record:

- [2026-07-08-002-fabricator-same-phone-identity-rule-compatibility.md](./migrations/2026-07-08-002-fabricator-same-phone-identity-rule-compatibility.md)

## 2026-07-08 - Fabricator Bid Rule Fallbacks For Legacy Account Shapes

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.3`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore bid-access helpers now recognize fabricator callers through additional shared user markers including `accountStatus`, `verificationStatus`, `fabricatorType`, `workCategoryCode`, and `fabricatedWorkCategoryCode`
- fabricator city and trade resolution now fall back to the caller-owned `fabricators/{uid}` document when the shared `users/{uid}` record is incomplete or still homeowner-first

Why:

- some live fabricator sessions still arrive on partially-migrated shared account shapes where the app can classify the user as a fabricator, but the stricter Firestore helper could still reject bid listing and project reads
- the live bid screens need the same fallback tolerance in rules that the fabricator app already uses in its own access-state handling

Related migration record:

- [2026-07-08-003-fabricator-bid-rule-fallbacks-for-legacy-account-shapes.md](./migrations/2026-07-08-003-fabricator-bid-rule-fallbacks-for-legacy-account-shapes.md)

## 2026-07-03 - Baseline Governance And Contract Documentation

- `schema_version`: `2026.07.03.1`
- `firestore_rules_version`: `2026.07.03.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What was established:

- root deploy files remain the operational Firebase authority
- `backend/firebase/` now defines the readable shared backend contract
- Firestore collections and Storage paths were documented from the current root rules
- current composite indexes were cataloged from the root indexes file
- per-app migration rule documents were added so every app knows how to change shared backend contracts safely

Related migration record:

- [2026-07-03-001-shared-firebase-governance-baseline.md](./migrations/2026-07-03-001-shared-firebase-governance-baseline.md)

## 2026-07-03 - Fabricator Access Compatibility Fix

- `schema_version`: `2026.07.03.2`
- `firestore_rules_version`: `2026.07.03.2`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What changed:

- `bid_projects` list visibility now allows signed-in fabricators to fetch marketplace listings that the app then filters client-side by taxonomy
- `notifications` rules now honor both `targetUserId` and legacy `userId` ownership fields for read, list, create, and update paths

Why:

- the fabricator app was logging in successfully but failing to fetch bids, submitted project state, and notifications because the runtime rule contract no longer matched the app's live query shapes and historical notification documents

Related migration record:

- [2026-07-03-002-fabricator-access-compatibility-fix.md](./migrations/2026-07-03-002-fabricator-access-compatibility-fix.md)

## 2026-07-03 - Fabricator Verification Prompt And Response Read Compatibility

- `schema_version`: `2026.07.03.3`
- `firestore_rules_version`: `2026.07.03.3`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What changed:

- fabricator response reads under `bid_projects/{projectId}/responses/{responseId}` now allow the signed-in fabricator to perform direct existence reads against their own response doc path when the app checks `responses/{uid}` first
- fabricator auth and shell flows now treat `verification required` as a signed-in but limited access state rather than a forced immediate route push, with the app prompting for verification from the shell instead

Why:

- the fabricator app was still logging `PERMISSION_DENIED` on direct bid-response document lookups used to detect whether the signed-in vendor had already submitted a bid
- non-verified fabricators needed to remain signed in and able to browse the shell while being prompted to complete verification only when they choose or when they attempt protected actions

Related migration record:

- [2026-07-03-003-fabricator-verification-prompt-and-response-read-fix.md](./migrations/2026-07-03-003-fabricator-verification-prompt-and-response-read-fix.md)

## 2026-07-03 - Root-Only Shared Firebase Artifact Governance

- `schema_version`: `2026.07.03.3`
- `firestore_rules_version`: `2026.07.03.3`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.1`

What changed:

- retired the app-level mirrored shared `firestore.rules`, `firestore.indexes.json`, and `storage.rules` files under app folders
- updated shared Firebase governance so shared rules, indexes, and storage policy are managed only from the repo root
- updated app-facing migration docs and READMEs to treat app-local Firebase files as bootstrap or deployment helpers only

Why:

- mirrored shared backend artifacts were adding avoidable drift risk and duplicated update work
- the repo now uses one explicit root-only operational authority for shared Firebase deployment behavior

Related migration record:

- [2026-07-03-004-root-only-shared-firebase-artifacts.md](./migrations/2026-07-03-004-root-only-shared-firebase-artifacts.md)

## 2026-07-03 - Fabricator Verification Storage Content-Type Compatibility Fix

- `schema_version`: `2026.07.03.4`
- `firestore_rules_version`: `2026.07.03.3`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.2`

What changed:

- relaxed the shared Storage policy for `fabricators/licenses/{uid}/...` uploads so signed-in fabricators can upload verification license images when Firebase Storage reports a valid image content type that is not exactly one of the previously hard-coded two values

Why:

- the fabricator verification flow was signing users in successfully but failing the company-license upload with `StorageException` `403 Permission denied` during verification submission
- the app already restricts the selected file to JPG or PNG, so the shared Storage policy only needed to stop over-constraining the reported image MIME subtype

Related migration record:

- [2026-07-03-005-fabricator-verification-storage-content-type-compatibility-fix.md](./migrations/2026-07-03-005-fabricator-verification-storage-content-type-compatibility-fix.md)

## 2026-07-04 - Fabricator Verification Access Alignment And Shared Trade-Code Fix

- `schema_version`: `2026.07.04.1`
- `firestore_rules_version`: `2026.07.04.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.03.2`

What changed:

- aligned the root Firestore helper that maps `fabricatedWorkCategoryCode` to `fabricatorType` with the live homeowner and fabricator app contract:
  - `FWC-1` -> `aluminum_upvc`
  - `FWC-2` -> `iron_steel`
  - `FWC-3` -> `wood`
  - `FWC-4` -> `ceilings`
- allowed `wood` as a valid shared fabricator trade type in the root Firestore rules
- corrected the readable shared Storage schema documentation so the `fabricators/licenses/{uid}/**` upload policy matches the already-live `image/*` content-type rule

Why:

- newly verified fabricators were being written with the newer cross-app work-category codes, but the root Firestore rule helper still interpreted those codes using an older mapping
- that drift risked misclassifying fabricators for shared bid-access decisions after verification, even though the apps themselves had already moved to the newer category contract
- the readable Storage schema doc still lagged behind the root Storage rule that was introduced to unblock phone-auth fabricator license uploads

Related migration record:

- [2026-07-04-001-fabricator-verification-access-alignment-and-shared-trade-code-fix.md](./migrations/2026-07-04-001-fabricator-verification-access-alignment-and-shared-trade-code-fix.md)

## 2026-07-04 - Fabricator License Storage Upload Compatibility Hardening

- `schema_version`: `2026.07.04.2`
- `firestore_rules_version`: `2026.07.04.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.1`

What changed:

- hardened the shared Storage rule for `fabricators/licenses/{uid}/**` so owner uploads still pass when Android reports:
  - a normal `image/*` content type
  - `application/octet-stream`
  - no content type metadata at all
- aligned the shared size guard with the app-side validator by allowing files up to and including `5 MB`

Why:

- the fabricator verification flow is still failing with `firebase_storage/unauthorized` on Android during company-license upload
- the app already restricts selection to JPG or PNG and already enforces the same 5 MB limit client-side, so the safest shared backend fix is to make this one Storage path tolerant of Android upload metadata differences without widening access to other app paths

Related migration record:

- [2026-07-04-002-fabricator-license-storage-upload-compatibility-hardening.md](./migrations/2026-07-04-002-fabricator-license-storage-upload-compatibility-hardening.md)

## 2026-07-04 - Fabricator License Owner Upload Rule Simplification

- `schema_version`: `2026.07.04.3`
- `firestore_rules_version`: `2026.07.04.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.2`

What changed:

- simplified the shared owner-upload rule for `fabricators/licenses/{uid}/**`
- owner uploads on that path now require only:
  - a signed-in caller
  - caller uid equal to the `{uid}` path segment
  - file size at or below `5 MB`
- removed content-type gating from that single owner-upload path so Android upload-session metadata cannot cause false `unauthorized` responses for valid license images

Why:

- the fabricator app is still hitting `firebase_storage/unauthorized` during upload even after allowing broader MIME metadata shapes
- the app already restricts the picked file to JPG or PNG before upload, so the narrowest reliable backend fix is to stop evaluating content type in the shared Storage rule for this one owner-scoped verification path

Related migration record:

- [2026-07-04-003-fabricator-license-owner-upload-rule-simplification.md](./migrations/2026-07-04-003-fabricator-license-owner-upload-rule-simplification.md)

## 2026-07-04 - Fabricator License Owner Upload Metadata-Independence Fix

- `schema_version`: `2026.07.04.3`
- `firestore_rules_version`: `2026.07.04.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- removed the remaining shared Storage `request.resource.size` dependency from the owner helper used by `fabricators/licenses/{uid}/**`
- owner uploads on that one fabricator verification path now require only:
  - a signed-in caller
  - caller uid equal to the `{uid}` path segment
- kept the surrounding read rules and admin/support access unchanged for all other shared Storage paths

Why:

- live runtime diagnostics now show the upload is reaching the correct production bucket as the correct signed-in `fabricator` user on the correct owner path, but Android resumable upload session creation is still returning `403 Permission denied`
- the safest next backend fix is to stop depending on upload-session request metadata for this one owner-scoped verification path and keep all other shared Storage behavior unchanged

Related migration record:

- [2026-07-04-004-fabricator-license-owner-upload-metadata-independence-fix.md](./migrations/2026-07-04-004-fabricator-license-owner-upload-metadata-independence-fix.md)

## 2026-07-04 - Fabricator Verification Owner Firestore Write Narrowing

- `schema_version`: `2026.07.04.4`
- `firestore_rules_version`: `2026.07.04.2`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- narrowed owner-write access for `fabricators/{uid}` so signed-in fabricators can submit only the verification-related profile fields needed by the fabricator verification flow
- narrowed owner-write access for `fabricators_verification/{uid}` so signed-in fabricators can submit only the expected verification payload fields and only verification-submission statuses
- kept admin/support and office review access unchanged for the broader fabricator review workflow

Why:

- live runtime diagnostics now show the fallback Storage upload succeeds but Firestore rejects the following owner-scoped write: `fabricators/{uid}`
- the shared Firestore contract needed an explicit owner-verification write rule instead of relying on the broader fabricator document permission branch

Related migration record:

- [2026-07-04-005-fabricator-verification-owner-firestore-write-narrowing.md](./migrations/2026-07-04-005-fabricator-verification-owner-firestore-write-narrowing.md)

## 2026-07-04 - Fabricator Verification Merge-Update Firestore Compatibility

- `schema_version`: `2026.07.04.5`
- `firestore_rules_version`: `2026.07.04.3`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- split owner-scoped verification writes on `fabricators/{uid}` into separate create and update checks
- changed the owner update rule to validate only the changed verification-owned fields during merge updates instead of validating every pre-existing field on the shared fabricator document
- applied the same create versus update split to `fabricators_verification/{uid}` so re-submissions preserve existing immutable fields such as `createdAt`

Why:

- the latest live runtime logs now show the app uploads successfully to the fallback Storage path, then fails on a merge write to `fabricators/{uid}` because the rule was evaluating the full merged document shape
- the shared backend needed merge-aware owner validation so existing admin-managed or legacy fields on shared fabricator documents do not block safe verification submissions

Related migration record:

- [2026-07-04-006-fabricator-verification-merge-update-firestore-compatibility.md](./migrations/2026-07-04-006-fabricator-verification-merge-update-firestore-compatibility.md)

## 2026-07-04 - Fabricator Verification Owner Direct-Read Firestore Clarification

- `schema_version`: `2026.07.04.6`
- `firestore_rules_version`: `2026.07.04.4`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- split `fabricators/{uid}` and `fabricators_verification/{uid}` access into explicit owner `get` rules and staff-only `list` rules
- kept owner writes unchanged while clarifying that collection-style listing remains restricted to admin and office review roles
- aligned the fabricator app to treat the pre-write Firestore existence check as best-effort so verification submission can continue when that read is denied

Why:

- the latest live runtime logs now show the fallback Storage upload succeeds and the next failing operations are Firestore reads on `fabricators/{uid}` and `fabricators_verification/{uid}` before any merge write starts
- the shared backend needed a direct-read versus list clarification so the verification flow does not depend on broader directory-style read scope

Related migration record:

- [2026-07-04-007-fabricator-verification-owner-direct-read-firestore-clarification.md](./migrations/2026-07-04-007-fabricator-verification-owner-direct-read-firestore-clarification.md)

## 2026-07-04 - Fabricator Verification Inline Owner Firestore Rule Simplification

- `schema_version`: `2026.07.04.7`
- `firestore_rules_version`: `2026.07.04.5`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- inlined the owner `get`, `create`, and `update` rule predicates directly inside `fabricators/{uid}`
- inlined the owner `get`, `create`, and `update` rule predicates directly inside `fabricators_verification/{uid}`
- kept the same field allowlists and owner-only scope, but removed dependence on helper functions for the two live-failing verification document paths

Why:

- live production logs still showed `PERMISSION_DENIED` on owner reads and owner writes for `fabricators/{uid}` and `fabricators_verification/{uid}` even after deploying the helper-based shared owner rule path
- the safest next step was to flatten those two rule branches into direct predicates so the production verification flow depends on the smallest possible Firestore rule surface

Related migration record:

- [2026-07-04-008-fabricator-verification-inline-owner-firestore-rule-simplification.md](./migrations/2026-07-04-008-fabricator-verification-inline-owner-firestore-rule-simplification.md)

## 2026-07-04 - Canonical Phone Identity Stabilization On Existing Shared Collections

- `schema_version`: `2026.07.04.8`
- `firestore_rules_version`: `2026.07.04.5`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- expanded the shared OTP callable contract so phone-auth identity resolution now treats `phone_account_index/{phoneE164}` as the canonical uniqueness lock for public homeowner and fabricator phone flows
- preserved `users/{uid}.role` as the legacy backward-compatible primary role while merging additive public access through `roles[]`
- added a fabricator-specific shared resolver path that can reuse an existing homeowner uid for the same verified phone number instead of creating another client-stamped Firestore identity

Why:

- the production project already contains duplicate `users/{uid}` records for the same phone number, and the fabricator app was still treating a fresh client-side phone sign-in as identity truth
- the safe first phase is to block new duplicates and reuse the existing shared collections instead of redesigning the schema or auto-merging production identities

Related migration record:

- [2026-07-04-009-canonical-phone-identity-stabilization.md](./migrations/2026-07-04-009-canonical-phone-identity-stabilization.md)

## 2026-07-04 - Shared Firebase Functions Home Consolidation

- `schema_version`: `2026.07.04.9`
- `firestore_rules_version`: `2026.07.04.5`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- moved the shared Firebase Functions package from the old repo-root `functions/` folder to `backend/firebase/functions/`
- updated the root `firebase.json` deploy contract so Functions now deploy from `backend/firebase/functions` under the `getestimates-backend` codebase
- removed duplicated app-level Firebase CLI config files and stale homeowner-only function package copies so the repo has one shared Firebase deployment entry point

Why:

- the repo already uses one shared Firebase backend across homeowner, fabricator, office suite, admin-panel, and website
- keeping multiple app-local Firebase CLI configs and duplicate function packages increased drift risk and made it easier to deploy the wrong backend source accidentally

Related migration record:

- [2026-07-04-010-shared-firebase-functions-home-consolidation.md](./migrations/2026-07-04-010-shared-firebase-functions-home-consolidation.md)

## 2026-07-05 - Blog Publishing Admin Panel Permission Alignment

- `schema_version`: `2026.07.05.1`
- `firestore_rules_version`: `2026.07.05.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- added the shared `blog_posts` collection contract for public website blog publishing
- allowed public reads only for published blog posts
- aligned draft, publish, update, and delete access with recognized admin-panel profiles, including accounts marked with `isAdmin`, `adminPanel`, `adminScope: admin_panel`, `portal: admin_panel`, or an allowed `adminPanelRole`

Why:

- the admin Blog Manager route could open for valid admin-panel users, but Firestore could still deny `blog_posts` reads and writes when the user's profile used admin-panel flags instead of one of the narrower role strings
- the website needs public read access to published posts while draft content remains protected

Related migration record:

- [2026-07-05-001-blog-publishing-admin-panel-permission-alignment.md](./migrations/2026-07-05-001-blog-publishing-admin-panel-permission-alignment.md)

## 2026-07-14 - Fabricator Subscription Authority And Public Lead Messaging

- `schema_version`: `2026.07.14.1`
- `firestore_rules_version`: `2026.07.14.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.14.1`

What changed:

- added the shared `fabricator_subscriptions/{uid}` authority contract for Fabricator trial, paid period, grace, cancellation, and revocation state
- added the shared `fabricator_subscription_payment_requests/{requestId}` contract for manual payment screenshot review
- added the shared `fabricator_public_threads/{threadId}` public lead chat contract so homeowners can initiate direct profile contact with Fabricators
- added the shared Storage path `fabricators/subscriptions/payment_proofs/{uid}/{requestId}/**`
- added shared Firebase Functions to initialize missing Fabricator subscription records from `users/{uid}.createdAt` and to mirror public-safe subscription entitlement fields into `fabricators/{uid}` and summary fields into `users/{uid}`

Why:

- Fabricator subscription is now a product-facing shared backend contract instead of a placeholder UI-only flow
- homeowner public-profile messaging needed a shared rule-backed contract where lead creation stays open but Fabricator reply is entitlement-gated
- Office Suite operations needed one shared manual payment review queue and one shared place to manage payment destination details and plan metadata

Related migration record:

- [2026-07-14-001-fabricator-subscription-model-and-management.md](./migrations/2026-07-14-001-fabricator-subscription-model-and-management.md)

## 2026-07-14 - Fabricator Subscription Yearly Plans And Discount Management

- `schema_version`: `2026.07.14.2`
- `firestore_rules_version`: `2026.07.14.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.14.1`

What changed:

- expanded `app_config/subscription_catalog` so Fabricator subscriptions can expose both monthly and yearly plan variants
- added Office Suite-managed yearly discount metadata and derived yearly pricing to the shared plan catalog
- extended Fabricator payment-proof and subscription mirror flows to preserve the selected billing interval

Why:

- yearly Fabricator subscription plans now need to be selectable in-app instead of remaining a placeholder toggle
- Office Suite needs one shared place to manage yearly discounts without hand-editing raw Firestore data
- subscription approvals and mirrored status need to distinguish monthly and yearly paid access correctly

## 2026-07-20 - Window Mesh Pricing Split

- `schema_version`: `2026.07.20.1`
- `firestore_rules_version`: `2026.07.14.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.14.1`

What changed:

- added `meshSlidingPkrSqft` to `app_config/material_pricing`
- retained `meshZigzagHingedPkrSqft` for Open Hinged Zigzag Fly Mesh
- documented the legacy fallback that uses the Hinged rate when an older pricing document has no Sliding rate

Why:

- Sliding Mesh and Open Hinged Zigzag Fly Mesh are distinct estimate choices and require independently managed rates
- Homeowner and Admin marketplace budget calculations must resolve the same rate from the same shared pricing document
- Fixed Windows must never receive a mesh charge

## 2026-07-20 - Promoted Category Pricing Contracts

- `schema_version`: `2026.07.20.2`
- `firestore_rules_version`: `2026.07.14.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.14.1`

What changed:

- added centrally managed `lines[]` rate IDs for independent Railings, Safety Grills, and Ceilings estimates
- retained `railings_grills.default` as a migration fallback for older pricing documents
- documented area, unit-rate, pricing-source, and category-specific selections in `bid_projects.estimatePayload`
- documented per-panel Wardrobe Panel specifications in marketplace payloads

Why:

- every implemented Homeowner estimate needs the same Admin-owned pricing source in online and offline/default paths
- promoted Railings and Safety Grills categories require independent rates
- Fabricators need the dimensions and product selections that produced the homeowner budget
## 2026-07-20 - Material Pricing Initialization Policy

- `schema_version`: `2026.07.20.3`
- `firestore_rules_version`: `2026.07.20.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.14.1`

What changed:

- allowed authorized Admin, Support, CTO, and Superadmin users to create `app_config/material_pricing` when initializing a fresh environment
- retained the existing public-read and role-restricted update behavior

Why:

- a new environment must be able to persist the complete Material Pricing V2 document without requiring a manually seeded record

## 2026-08-03 - Cross-App Inspiration Tag Vocabulary

- `schema_version`: `2026.08.03.1`
- no Firestore rule, index, or Storage policy change

What changed:

- defined `categoryTags` as the shared visible-tag contract for Admin, Website, Homeowner, and Fabricator
- retained `displayTags` only as a compatibility fallback and `searchKeywords` as search-only metadata
- added the approved Railings and Safety Grills vocabularies
- added `CNC` to the approved Railings vocabulary
- defined `grill` and `grills` as aliases of `safety_grills`

Why:

- every client must display and filter with the same admin-selected taxonomy
- safety-grill products must not be classified as Railings

## 2026-08-03 - Recoverable Admin Design Trash

- `schema_version`: `2026.08.03.2`
- no Firestore rule, index, or Storage policy change

What changed:

- defined `product_drafts.status = "trash"` as the recoverable deletion state
- added `previousStatus` and `trashedAt` lifecycle metadata
- retained permanent document and Storage deletion only inside the Admin Trash module

Why:

- admins need to recover designs removed accidentally from the review queue
- destructive deletion should require a separate, explicit action

## 2026-08-04 - Georgian Bar Window Area Pricing

- `schema_version`: `2026.08.04.1`
- no Firestore rule, index, or Storage policy change

What changed:

- added `georgianBarPkrSqft` to `app_config/material_pricing`
- defined the field as the Aluminum-window area add-on used when
  `is_georgian_bar_enabled` is true

Why:

- Georgian Bar no longer needs a design selection, but it still needs a
  consistent price based on each window's square-foot dimensions
- Admin and Homeowner budget calculations must resolve the same shared rate

## 2026-08-04 - Main Gate Automation Fixed Add-on

- `schema_version`: `2026.08.04.2`
- no Firestore rule, index, or Storage policy change

What changed:

- defined `products.materialPricesByPillar.automatic` as a fixed PKR add-on
- retained `with_ms_pillar` and `without_ms_pillar` as PKR/SFT base rates
- clarified that `materialPricePerSqft` is never derived from the automation add-on

Why:

- Automatic Gate pricing must be added once, independently of the gate dimensions
# 2026-08-27 - Architect provider support threads

- Extended the existing callable provider-support contract to authenticated Architect accounts.
- Architect conversations use `architect_support_{uid}` with `requesterRole: architect` and `architectId`, while existing Fabricator thread identities remain unchanged.
- Kept support access authenticated and role-checked by the callable backend.

## 2026-08-28 - Owner-safe professional membership bootstrap

- `firestore_rules_version`: `2026.08.28.1`
- no collection, index, or Storage policy change

What changed:

- allowed an authenticated owner to create a new Fabricator or Designer user
  identity with one matching professional role
- allowed existing accounts to append exactly one `fabricator` or `architect`
  membership while preserving every existing role
- kept verification approval and office/admin roles server-authoritative

Why:

- WhatsApp custom-token authentication must be able to establish the selected
  professional membership before the shared access coordinator resumes the
  original protected action
- multi-role users must not lose an existing Homeowner or professional role
  when switching workspaces

## 2026-08-29 - Authenticated stories read compatibility

- `firestore_rules_version`: `2026.08.29.2`
- no collection, index, or Storage policy change

What changed:

- changed `stories/{storyId}` reads to require Firebase Authentication only
- retained owner and payload validation for story creation, and owner-only
  update/delete access

Why:

- the shared stories feed is intentionally visible across signed-in homeowner
  and fabricator clients
- legacy homeowner accounts may not yet have `users/{uid}.role`, so the prior
  profile-role gate denied valid `ownerType == fabricator` feed listeners

## 2026-08-29 - Role-scoped review OTP numbers

- `schema_version`: `2026.08.29.2`
- no Firestore rule, index, Storage policy, or collection-shape change

What changed:

- defined three exact review-login phone identities for the shared WhatsApp OTP
  callable contract:
  - Homeowner: `+923000000000`
  - Fabricator: `+923000000001`
  - Designer/Architect: `+923000000002`
- defined `123456` as the fixed review OTP for those identities
- kept each phone restricted to its matching normalized `requestedRole`
- kept Firebase App Check, short-lived hashed OTP sessions, one-time
  consumption, attempt limits, and normal account resolution in place
- review-number requests return before the Meta WhatsApp delivery call

Why:

- internal and store-review testing needs deterministic credentials without
  sending a real WhatsApp message
- Fabricator and Designer review identities must not share a role mapping

## 2026-09-01 - Homeowner chat response subtitle persistence

- `schema_version`: `2026.09.01.1`
- no Firestore rule, index, Storage policy, or collection-path change

What changed:

- added optional `responseSubtitle` to assistant messages written under
  `support_threads/{threadId}/messages/{messageId}`
- kept the existing structured response title, items, actions, chat ID, and
  support-ticket fields unchanged

Why:

- the Homeowner app now reconstructs the complete Worker-issued response card
  from saved history instead of dropping the subtitle shown on the website

## 2026-09-01 - Additive Office Suite support desk controls

- `schema_version`: `2026.09.01.2`
- no existing WhatChimp endpoint, secret, route, or website/app connection changed
- no composite index or Storage policy change

What changed:

- added optional support-thread assignment and delivery metadata
- added Support Desk-only `internal_notes` under each support thread
- added server-only `support_message_operations` idempotency/audit records
- added an authenticated callable for optional direct Meta WhatsApp delivery
- required the per-thread `officeSuiteDirectSendEnabled == true` opt-in before
  any direct Meta message can be sent

Why:

- Office Suite can manage the shared queue without disconnecting or replacing
  the current WhatChimp website and app integrations
- a per-thread opt-in prevents duplicate messages while both transports exist
- server-only operation records make retries idempotent and auditable

## 2026-09-02 - WhatChimp operations bridge

- `schema_version`: `2026.09.02.1`
- no existing website, Homeowner, Fabricator, Worker route, index, or Storage
  policy was removed or replaced

What changed:

- added server-only `support_provider_destinations/{threadId}` documents for
  provider delivery routing without exposing customer numbers to Office Suite
- added an explicit deny-all client rule for the private destination path
- added authenticated Support Desk callables for sanitized WhatChimp resource
  snapshots, in-window replies, and allowlisted subscriber actions
- allowed approved direct-Meta templates to resolve the same private
  destination when a mirrored thread has no customer number on its public root

Why:

- Office Suite needs live provider resources and replies while preserving the
  existing WhatChimp website and mobile-app integration
- a private routing collection keeps the operator experience numberless and
  prevents customer phone data from entering readable support-thread fields
## September 4 Completion - Retry Receipts And Deletion Coordination

- Added immutable owner-scoped `users/{uid}/designerProjectUploadReceipts/{operationId}` for atomic Designer upload replay prevention; no entitlement authority.
- Added private `account_deletion_media_holds/{uid}/operator_reviews/{operationId}` acknowledgement receipts. Media remains retained for manual review.
- Protected account deletion claims against OTP cancellation and owner deadline changes; preserve the user processing marker until Auth deletion succeeds.
- Preserve KYC cleanup tombstones through account deletion and purge private leased objects separately.
- Deployed root policy/indexes and six affected Functions; verified live rule equality, ACTIVE Functions, READY cleanup indexes and ENABLED scheduler. All six Firebase emulator suites pass.

## 2026-09-07 - Admin promotional notification contract
Existing notifications collection gains optional createdBy/campaignId audit fields and announcement action. No rules, indexes, backfill, or breaking change. See [contract](./admin-promotional-notifications.md). Existing clients remain compatible.

## 2026-09-07 - Homeowner broadcast audience and push diagnostics

- The notification sender now writes optional `notifications/{id}.pushDelivery` with status, attempted/accepted/failed device counts, FCM error-code counts, and server updatedAt. Old records are not backfilled or resent.
- Token selection combines current and legacy fields; invalid-token cleanup preserves concurrently refreshed legacy tokens. Transient per-device failures receive bounded retries without resending accepted devices.
- Admin reads individual records using existing get permissions. Delivery fields are diagnostic only under existing ownership rules, not an authorization/billing signal. No new collection, index, Storage policy, or rules deployment is needed.
- Root Firebase configuration, rules, indexes and Storage rules were reviewed. Unrelated existing rules changes remain outside this release.

## 2026-09-07 - Admin instant-estimate drafts

Added admin_instant_estimates as an admin/support-only draft snapshot collection. Customer association does not grant homeowner read access or publish into saved_estimates. Root rules preserve creation identity/timestamp and enforce nonempty bounded item lists and positive totals. Existing products and app_config/material_pricing remain pricing authorities; no new index, storage policy or migration. See admin-instant-estimation.md.

## 2026-09-07 - Professional announcement audiences

Admin notifications now support `audience: professional` for fabricator and designer/architect recipients, alongside `audience: homeowner`. This is additive campaign audit metadata; existing targetUserId ownership, fcmTokens registration and pushDelivery contracts remain unchanged. See [professional notifications](professional-notifications.md). Root rules/indexes/Storage require no deployment for this extension.

## 2026-09-11 - Gauge Calculator Running-Foot Correction

- Owner corrected gauge figures to kg per running foot; new input uses one length and quantity, retaining PKR 300/kg as the current material rate.
- Masters persist weightPerFoot and running_ft basis on save. Earlier masters normalize at the data boundary; historical area snapshots remain unchanged and explicitly labeled.
- New snapshots store totalLength and pricePerFoot. Root rules for both shapes passed emulator checks and deployed successfully; staff access remains unchanged.
- Authenticated localhost verification: 10 ft at 1.125 kg/ft gives 11.25 kg and PKR 3,375 material cost. Admin Hosting was not deployed.

## 2026-09-11 - Wrought Iron Master Data

- Added optional gauge.categoryId and category.materialId links to the existing master document.
- Wrought Iron uses 2 Sutar / 6 mm and 4 Sutar / 12 mm at PKR 400/kg. Unknown kg/ft values remain null and prevent calculation.
- Saved through the authenticated admin UI. No rules, indexes, Storage or function deployment required.

## 2026-09-11 - Gauge Material Assignments

- Added optional gauges[].materialId in the existing calculator master. Settings saves explicit assignments; legacy rows resolve from category.materialId or the existing Mild Steel material without a database backfill.
- Calculator gauge lists and validation follow selected material independently of product category. New materials do not inherit gauges; material deletion checks gauge dependencies.
- Reviewed root Firebase config, rules, indexes and Storage authority. Existing staff-only bounded master writes cover the additive field; no deployment is required. History is unchanged.

## 2026-09-11 - Calculator Product Dimensions

Optional input.height and input.width store finished dimensions in feet on new running-foot snapshots. Existing snapshots remain unchanged. Running length continues to determine weight and price; existing root rules cover the additive input fields. No deployment required.

## 2026-09-11 - Approved Frame Perimeter

Supersedes the earlier manual-length UI and descriptive-only dimensions: the owner approved 2 × (height + width). New input/result snapshots mark lengthMode as frame_perimeter, retain calculationBasis running_ft, require positive height/width in feet and derive totalLength from perimeter × quantity. New UI saves omit manual length/lengthUnit. Existing history remains immutable; reused inputs recalculate from dimensions using current rates. Root rules already accept these fields; no deployment required.

## 2026-09-11 - Area Pricing Supersedes Perimeter

Owner explicitly approved area-based weight: height × width × quantity × kg/sq ft. Current master weightPerFoot remains a compatibility storage alias for the same owner-provided numbers; current UI interprets them as kg/sq ft. New snapshots expose gauge.weightPerSqft, totalArea, areaPerPiece, pricePerSqft and measurementBasis area_sqft. They omit result.calculationBasis and use the existing staff-only area snapshot rule branch. Old saved records are not rewritten. Current save calculations always use the area adapter. Local UI verified 6 × 20 × 1.5 = 180 kg and PKR 54,000 at PKR 300/kg. No deployment or master backfill performed.

## 2026-09-11 - Labour Per Square Foot

Current calculation inputs use charges.labour.mode per_sqft; labour total is value × height × width × quantity. Existing snapshot maps support the additive mode without changing root access rules. Discounts use the subtotal including labour. Historical totals remain unchanged.


## 2026-09-18 - WhatsApp bot v2 and operation recovery (staged rollout)

The shared bot contract adds private state/operation documents under existing server-only support_message_operations. Operation states are prepared, delivery_started, needs_review and complete. Private wa_maintenance_cursor stores bounded recovery pagination. Existing support_threads gain botFlowVersion, botService, botRequestSummary, botNeedsAttention, botOperationStatus, assignmentStatus, assignmentError, handoffReason and supportRating. Recovery audit notes use the existing internal_notes subcollection.

A 15-minute scheduled function flags interrupted or failed sends older than two minutes without resending. The role-authorized reviewWhatChimpBotOperation callable records a staff-reviewed accepted/not_sent outcome and an audit note. Completed operation message bodies, decisions, tokens and review notes are redacted after 30 days; minimal deduplication tombstones remain, unresolved operations remain intact, and conversation/attachment retention is unchanged. The job processes 200 records per invocation with a durable cursor.

Office Suite provider assignment/resolve/reopen actions mirror their successful outcome into shared thread ownership/status. Direct changes in the WhatChimp dashboard still require provider-event integration and are not automatically synchronized by this patch. No rules, indexes or Storage policy changes; existing root rules deny client access to control and destination records. See migrations/2026-09-18-001-whatchimp-bot-v2.md.

- 2026-09-18: Local estimation inquiry extension adds optional fields to existing leads and support threads; no historical data backfill or rule/index change. Ordered staff stages and form-prefill association are implemented as authenticated callables. Not deployed; see firestore_schema.md and the bot contract.
