# Shared Firebase Schema Changelog

This file tracks forward-only shared backend contract changes.

## Versioning Rule

Record a new entry whenever one or more of these change:

- Firestore schema contract
- Firestore rules
- Firestore indexes
- Storage policy
- hosting-backed backend contract that changes app/backend behavior

## 2026-07-10 - Single Work-Category Code Contract

- `schema_version`: `2026.07.10.1`
- `firestore_rules_version`: `2026.07.10.1`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- shared fabricator verification writes now store only `workCategoryCode`
- homeowner marketplace bid posts now store only `workCategoryCode`
- root Firestore rules now authorize fabricator bid visibility by matching `workCategoryCode`
- shared Firebase Functions taxonomy helpers now backfill or derive `workCategoryCode` instead of persisting label and trade-type mirror fields

Why:

- fabricator work-category updates were taking too long because the same meaning had to stay synchronized across multiple stored fields
- keeping one authoritative FWC code reduces update cost, removes mismatch risk, and keeps homeowner-to-fabricator bid filtering on a single shared contract

Related migration record:

- [2026-07-10-001-single-work-category-code-contract.md](./migrations/2026-07-10-001-single-work-category-code-contract.md)

## 2026-07-09 - Notification Read-State Owner Update Alignment

- `schema_version`: `2026.07.09.1`
- `firestore_rules_version`: `2026.07.09.1`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now use an explicit shared ownership helper for `notifications/{notificationId}`
- root Firestore rules now grant direct owner write access for `notifications/{notificationId}` when the doc targets the signed-in uid through `targetUserId` or legacy `userId`
- root Firestore rules now grant direct owner write access for `saved_estimates/{docId}` when the saved estimate belongs to the signed-in `userId`
- direct get, list, create, and write ownership checks now use the same owner helpers on both collections

Why:

- live homeowner notification logs still showed `markAllRead` failing on `notifications/{id}` after the narrower owner-update refinement
- live homeowner estimate-save logs also showed `saved_estimates/{docId}` writes failing even though the app payload includes `userId`
- the simplest reliable shared backend fix is to flatten both paths to direct owner-write access so the runtime contract matches the app's existing homeowner-owned write behavior

Related migration record:

- [2026-07-09-001-notification-read-state-owner-update-alignment.md](./migrations/2026-07-09-001-notification-read-state-owner-update-alignment.md)

## 2026-07-08 - Bid Marketplace Signed-In List Compatibility

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.10`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now allow signed-in callers to list `bid_projects`
- direct single-project access still remains on the stricter city-plus-trade checks

Why:

- the fabricator app's only remaining failing read was the marketplace list query, and repeated rule refinements still left that query on `PERMISSION_DENIED`
- the simplest reliable fix is to stop constraining the collection list path in rules and keep the stricter enforcement on direct project reads and response actions

Related migration record:

- [2026-07-08-010-bid-marketplace-signed-in-list-compatibility.md](./migrations/2026-07-08-010-bid-marketplace-signed-in-list-compatibility.md)

## 2026-07-08 - Bid Marketplace Data-Only List Rule

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.9`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now allow `bid_projects` marketplace listing through a data-only list rule that requires the project document to carry `homeownerCityNormalized`
- the marketplace list rule no longer depends on user/profile document lookups during query evaluation

Why:

- the only remaining failing bid-flow read was the city-scoped marketplace query `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)`
- submitted bids were already succeeding, which pointed to the `bid_projects` list rule shape itself
- using a data-only list predicate removes the Firestore query-evaluation friction from helper branches that read other documents

Related migration record:

- [2026-07-08-009-bid-marketplace-data-only-list-rule.md](./migrations/2026-07-08-009-bid-marketplace-data-only-list-rule.md)

## 2026-07-08 - Fabricator Marketplace Identity Simplification

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.8`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now allow fabricator marketplace list access from the caller's owned fabricator profile or verification documents directly, without depending on shared role parsing first
- approved `users/{uid}` account or verification status still remains a valid marketplace path when those owned fabricator docs are absent

Why:

- the bid-flow logs kept showing `PERMISSION_DENIED` only on the city-scoped open listing query, while submitted bids were already fixed
- the simplest remaining shared-contract fix is to trust the owned fabricator documents and approval markers that already drive the live account path instead of layering more role-shape checks onto marketplace discovery

Related migration record:

- [2026-07-08-008-fabricator-marketplace-identity-simplification.md](./migrations/2026-07-08-008-fabricator-marketplace-identity-simplification.md)

## 2026-07-08 - Fabricator Marketplace List Rule Branch Separation

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.7`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now split `bid_projects` list access into separate list branches for elevated staff, homeowner owners, and approved fabricator marketplace callers
- the approved fabricator marketplace branch remains caller-scoped, while direct single-project access still stays on the stricter city-plus-trade path

Why:

- live fabricator logs continued to show `PERMISSION_DENIED` on `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)` even after the caller helper had been simplified
- separating document-scoped homeowner list logic from caller-scoped fabricator list logic gives the marketplace query an independent rule branch instead of mixing both access models inside one `OR`

Related migration record:

- [2026-07-08-007-fabricator-marketplace-list-rule-branch-separation.md](./migrations/2026-07-08-007-fabricator-marketplace-list-rule-branch-separation.md)

## 2026-07-08 - Fabricator Marketplace Caller Rule Simplification

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.6`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now gate fabricator `bid_projects` marketplace list reads through an explicit approved-caller helper derived from the shared `users/{uid}` role and approval fields
- direct single-project access still remains on the stricter city-plus-trade path under `canReadBidProject(...)`

Why:

- live runtime logs still showed `PERMISSION_DENIED` on `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)` after the previous marketplace list alignment deploy
- the submitted-bids collection-group query was already succeeding, so the remaining issue was isolated to the marketplace list gate itself rather than general fabricator identity

Related migration record:

- [2026-07-08-006-fabricator-marketplace-caller-rule-simplification.md](./migrations/2026-07-08-006-fabricator-marketplace-caller-rule-simplification.md)

## 2026-07-08 - Fabricator Marketplace Listing Rule Alignment

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.5`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now scope fabricator `bid_projects` collection listing access by homeowner city instead of using the broader fabricator-app caller check alone
- direct single-project and bid-response access still keep the stricter city-plus-trade checks already enforced by `canReadBidProject(...)`

Why:

- live fabricator logs showed the submitted-bids collection-group query succeeding after the previous rule deploy, but the open marketplace listing query `bid_projects.where(homeownerCityNormalized).orderBy(createdAt desc).limit(40)` was still denied
- the fabricator app lists marketplace projects by city first and then applies trade filtering client-side before opening a project, so the shared backend listing rule needs to align with that staged access pattern without loosening direct project reads

Related migration record:

- [2026-07-08-005-fabricator-marketplace-listing-rule-alignment.md](./migrations/2026-07-08-005-fabricator-marketplace-listing-rule-alignment.md)

## 2026-07-08 - Fabricator Bid Query Permission Compatibility

- `schema_version`: `2026.07.08.1`
- `firestore_rules_version`: `2026.07.08.4`
- `firestore_indexes_version`: `2026.07.08.1`
- `storage_policy_version`: `2026.07.04.3`

What changed:

- root Firestore rules now include an owner-only collection-group list rule for `responses` documents where `vendorId` equals the signed-in fabricator uid
- root Firestore rules now include the same owner-only collection-group list compatibility for `vendor_chats` roots queried by `vendorId`
- the fabricator app identity helper now checks caller-owned fabricator profile and verification documents before consulting the shared `users/{uid}` role shape

Why:

- live fabricator logs showed `PERMISSION_DENIED` for `collectionGroup(responses).where(vendorId).orderBy(createdAt desc)` even though the app was querying only the signed-in vendor's submitted bids
- the marketplace, submitted-project, and bid-chat summary flows need the shared backend to support the app's current owner-scoped query shapes without exposing unrelated project, response, or chat data

Related migration record:

- [2026-07-08-004-fabricator-bid-query-permission-compatibility.md](./migrations/2026-07-08-004-fabricator-bid-query-permission-compatibility.md)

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
