# Cross-App Structural And Integration Audit

Date: 2026-09-10. Scope: Homeowner, Fabricator and Designer roles, Admin, Office Suite, shared packages and root Firebase contracts.

## Decision

Local remediation and automated regression QA completed for the confirmed findings below. This is NOT an unconditional production sign-off. Marketplace role policy, external store/push/device validation and deployment remain explicit gates. The owner-approved Office user-management role policy is now implemented locally with regression coverage, pending rollout and live smoke QA. No production data was modified, no paid purchase was made, and no deployment or native rebuild was performed.

Visual layout, navigation chrome, styling and control arrangement were preserved. Displayed estimate values, units, error feedback and the destinations of incorrectly wired actions were corrected.

## Method And Coverage Limits

- Read repo rules, architecture rules, changelog requirements, Firebase workflow and registry.
- Codebase Memory MCP is unavailable in this session; used current source, routes, DI registrations, SDK/callable references, root policies, regression tests and production builds. No exhaustive graph-coverage claim.
- Inspected root firebase.json, .firebaserc, firestore.rules, firestore.indexes.json and storage.rules. No duplicate app-local policy files were found in the targeted search. Native Firebase bootstrap stays app-local.
- Protected existing uncommitted work. This report distinguishes current remediation from the prior Fabricator audit.
- Automated tests cover sampled contracts and feature paths, not every production record, screen, native plugin, network condition or external service.
- No active Flutter run/attach session was available for hot reload. Widget tests ran; camera, push, store restore and signed device workflows were not exercised in this turn.

## Findings And Remediation

| ID | Priority | Confirmed Finding | Remediation / Result |
| --- | --- | --- | --- |
| S01 | P1 | Admin gallery deletion physically removed product/media before mirror cleanup; purchased references could break. | New reviewer callable atomically soft-withdraws product, all linked gallery mirrors and feed entries; retains media and purchase history. Client hard-delete and tombstone resurrection denied. |
| S02 | P1 | Expired manual-review retention holds triggered automatic permanent deletion. | Expiry now queues explicit retention review, removes automatic deadline and retains inventory/media. No automatic purge of unreviewed holds. |
| S03 | P1 | Legacy user approval could replace missing canonical professional KYC or current role in public visibility/chat. | Current professional role and canonical KYC are authoritative; account restrictions still override approval. Historical participant reads retained. |
| S04 | P1 | Office verification decisions could overwrite suspended/disabled/deletion account restrictions. | Review transactions read the current user and preserve hard restrictions while recording KYC decisions. |
| S05 | P2 | Notification listener cancellation raced account changes and could attach an old session. | Generation-fenced auth cancellation, listeners, errors and emissions; delayed-cancel regression added. |
| S06 | P1 | Office Fabricator deletion erased profile and verification records. | Soft removal hides the professional but retains KYC, profile and account history. |
| S07 | P1 | Legacy elevated email fallbacks did not require verified email ownership. | Verified tokens required for legacy super-admin, Office-domain, HR-inbox and reporter-email fallbacks in root policies; UID and assigned-role authority preserved. |
| S08 | P1 | Fabricator window summary used hard-coded brand amounts/specifications and saved total zero. | Shared pure Homeowner pricing package, live Admin Material Pricing V2 repository/use case/Cubit, actual selected specifications and saved total. No duplicate formula engine. |
| S09 | P2 | Correctly spelled Tempered did not select the tempered glass rate; only legacy Tampered did. | Shared parser accepts both spellings and excludes Non variants. |
| S10 | P1 | Estimate save dropped metadata, wrote duplicate notifications on retry, swallowed remote failures; marketplace posting only emitted a success notification. | Atomic deterministic save/notification identity, complete payload, price snapshots, account fencing and in-flight guard. Errors propagate. Unsupported marketplace posting fails honestly and does not create a locally posted project. Policy decision remains pending. |
| S11 | P1 | Panels lost dimensions/product identity before summary; simple product estimates used sample rates and incorrect units. | Product identity/dimensions/quantity forwarded, canonical product rate repository/Cubit, exact pillar variant rates, shared feet/area conversion. Missing prices fail closed. Panels do not invent an installation charge. |
| S12 | P2 | Saved preview displayed sample prices and opened every category in the window editor. | Persist total/quantity snapshots through entities/models/local storage; preview displays saved facts. Category-specific editor route and draft prefilling added. Legacy records remain readable; missing historical totals are not invented. |
| S13 | P2 | Window/panel Download & Share controls were no-ops. | Export repository/use case builds and shares a real PDF using existing dependencies. UI arrangement unchanged. |
| S14 | P2 | Partially failed Admin bulk withdrawal hid failed rows as if successful. | Only fulfilled withdrawal IDs are removed from the current list; regression added. |

## Source Map

- Catalog lifecycle: backend/firebase/functions/src/catalog_withdrawal.ts, published_media_retention.ts; apps/admin-panel/src/firebase/services.js and utils/catalogLifecycle.js.
- Professional policy: backend/firebase/functions/src/professional_visibility.ts, fabricator_public_projection.ts; root firestore.rules and storage.rules.
- Office decisions: apps/office_suite/lib/modules/architects/data/architect_review_service.dart and lib/features/fabricator_verification/data/datasources/fabricator_verification_remote_data_source.dart.
- Notification ownership: apps/fabricator-app/lib/features/notifications/data/datasources/notifications_remote_datasource.dart.
- Shared formula engine: packages/get_estimates_pricing; Homeowner retains compatibility exports and its Firestore adapter.
- Fabricator pricing/export/persistence: lib/features/estimates/shared, windows and aluminum_panels; lib/core/di/modules/estimate_dependencies.dart; lib/core/router/app_router.dart.
- Selection contract: apps/fabricator-app/lib/features/inspiration_gallery/application/usecases/build_inspiration_product_selection_action_usecase.dart.

## Integration Matrix

| Journey | Authority / Producer | Consumers / Checks |
| --- | --- | --- |
| Login, roles, KYC | Auth functions, users, canonical architect_verification/fabricators_verification, Office review | Both professional gates and public projections; approved, rejected, wrong-role, missing-KYC and suspended regressions. Test-login production enforcement was not weakened. |
| Designer catalog publishing | product_drafts, Admin moderation, products/inspiration_gallery, feed projection | Both galleries, creator identity, owner withdrawal, revision/cache invalidation and paid media retention. Prior deletion/cache regression suites rerun. |
| Estimates | Admin V2 material pricing and product-specific SFT/pillar prices | Homeowner and Fabricator share window and area formulas; Fabricator routes preserve product/dimensions; save, reopen and PDF data contracts tested. |
| Marketplace/bids | Root Homeowner project-create policy, Fabricator bid callables | Role/KYC/entitlement, taxonomy/city compatibility, idempotent bid messages and historical access tests. Fabricator project creation is not silently granted. |
| Messaging | Participant identities, block restrictions, canonical professional approval, operation IDs | Homeowner/Fabricator/Designer message contracts, duplicate replay, private histories and notification destinations checked by existing integration regressions. |
| Notifications | Root inbox/push producers plus client read tracking | Owner scope, delayed cancellation, retry-safe estimate notice, read-state preservation and route fallback tests. Actual FCM delivery remains device QA. |
| Purchases/subscriptions | Store verification functions and server-owned ledgers/entitlements; Admin/Office order review | Ownership, replacement-chain ordering, replay, purchased asset retention. Synthetic receipts do not certify live store configuration. |
| Office operations | Assigned roles, shared root collections, Office services | Full Office tests include payroll/finance, logging, review policy and WhatChimp workspace; no live salary, attendance, task or support records changed. |

## Architecture And Stack

- Flutter 3.47.0 / Dart 3.13.0 used locally; app SDK constraints remain compatible. No bulk dependency upgrade.
- New Flutter slices follow repository contract -> implementation -> use case -> Cubit -> view. Firebase remains in data adapters, not newly added widget code.
- Shared pricing is pure Dart and single-source. Existing app imports remain compatible via thin exports.
- Root Functions declare Node 22. Local Node runtime emitted tooling deprecation warnings during Vite; release Functions runtime remains Node 22.
- Admin uses React 19/Vite 8; Functions use TypeScript, firebase-admin and firebase-functions.
- npm audit --omit=dev reported zero production dependency advisories for Admin and Functions at this run. This does not cover all Dart/native SDK vulnerabilities or prove future safety.
- Root index definitions cover the inspected catalog, bids, notifications, salary/attendance, story and public-profile query families. New pricing reads are document reads and withdrawal uses an existing single-field productId query; no new composite index added.
- Architecture debt remains: direct Firestore access in several legacy Homeowner/Fabricator presentation files and many Office screens. Examples: homeowner_architect_profile_page.dart, homeowner_chat_threads_page.dart, role_selection_page.dart, architect_approval_pending_page.dart, fabricator_public_profile_page.dart. Incremental migration requires its own feature-level regression coverage; no risky wholesale rewrite was performed.
- Admin category-module production chunk remains about 1.04 MB before gzip; Browserslist data is stale. These are performance/tooling follow-ups, not fixed by hiding warnings.

## Verification

| Check | Result |
| --- | --- |
| Homeowner full Flutter suite | 163 passed |
| Fabricator/Designer full Flutter suite | 315 passed |
| Office Suite full Flutter suite | 68 passed after owner-approved user-management policy |
| Admin test suite | 93 passed |
| Functions TypeScript build and unit suite | 48 passed |
| Root Firestore/Storage emulator scripts | All nine scripts passed on final rules, including email fallback and atomic estimate retry tests |
| Flutter analysis | Homeowner, Fabricator and Office clean |
| Shared pure pricing analysis | Clean |
| Admin ESLint and production build | Passed again after partial bulk-handler fix |
| npm production dependency audits | Zero reported vulnerabilities in Admin and Functions |

Specific new regressions include atomic catalog withdrawal/replay, retained paid files, expired review hold retention, canonical professional projection, verified email ownership, notification cancellation race, shared window formula updates, correct tempered spelling, product route payloads, pillar rates, PDF bytes, saved snapshot round trip, legacy snapshot readability, account-switch save fence and partial bulk failure.

Initial analyzer/mock failures were fixed and rerun. A Firebase rerun initially failed because the default shell did not expose Java 21; using the existing OpenJDK 21 installation corrected the QA environment. Negative security tests intentionally log PERMISSION_DENIED, including policy-expression errors on denied paths; successful controls are asserted separately.

## Remaining Release Gates

1. **Marketplace policy resolved:** the owner confirmed buyer-project creation is Homeowner-only. Unsupported professional posting controls/handlers were removed from all four estimate summaries and the help answer corrected. Save/share and professional bidding remain unchanged; root buyer permissions are not widened.
2. **Office authorization policy (owner decision implemented locally):** only active CTO/admin/super admin may administer users/roles, including password management. Removed company-email, privileged-email and UID bypasses from users writes; retained self-profile fields and existing non-management reads. HR/Operations creation and profile-edit entry points now obey the same policy. Removed login-time email bootstrap/automatic account cleanup. Deployment and live role-by-role smoke QA remain pending; unrelated Office collection permissions were not widened or removed.
3. **External/native QA:** camera/microphone/media permissions, poor-network uploads, APNs/FCM delivery, physical device behavior and live signed purchase/restore/webhook delivery remain unverified here.
4. **Store operations:** unmatched verified notifications now have server-only retention, hourly retry and manual-review escalation logs; old clients may omit initiatingUid while supplied mismatches and receipt ownership violations remain denied. These changes passed emulator QA. Production deployment, alert destination configuration, console/IAM and real store sandbox delivery remain pending.
5. **Historical data:** added a read-only paginated KYC audit tool and verified it against emulator fixtures. Production inventory is blocked by expired Firebase credentials; canonical KYC missing on old approved accounts must be reconciled from reviewed evidence, never auto-approved. Old estimates without historical totals remain honest. No backfill or cleanup executed.
6. **Broader architecture:** repository migration and live Office role-by-role workflow QA are not complete. Do not describe the entire platform as proven error-free from this automated run.

## Rollout Order

Deploy and verify new catalog callable before the Admin client that invokes it. Coordinate root rules, retention function and public projection rollout with reviewed canonical KYC data and updated clients. Validate assigned-role/verified-email staff access before applying the stricter email policy. Release pricing clients only after validating configured product rates and pillar columns. Keep purchase files and deletion inventories intact; cleanup requires an explicit reviewed retention process.

No commit, push, deploy or release artifact is part of this audit turn.

## Final Re-Audit Record

- Reran all nine demo-project emulator scripts after the final root email-policy edits; positive controls and negative permission assertions passed.
- Reran Admin tests (93), lint and Vite build after the partial bulk-withdrawal fix.
- Final full client suites: Homeowner 163, Fabricator/Designer 315, Office 66. Functions: 48.
- New/modified task files pass whitespace checks. A pre-existing CRLF/trailing-whitespace change in Office analysis_options.yaml was left untouched.
- No confirmed failure remains in the executed regression matrix. The explicit policy, external-service, native-device and architectural gates above still prevent an unconditional error-free production claim.

## Production Readiness Recheck

Decision: not ready for an unconditional production release.

- Rechecked current source and dirty working tree, not just the earlier test summary. The latest fixes are still uncommitted locally; no deployment was performed in this review. The registry's August 31 deployed label describes a graph snapshot, not proof that today's application changes are live.
- Confirmed Fabricator `EstimatePublishRemoteDataSource.publishSavedProject` still always throws an unavailable-for-role error. This is a deliberate fail-closed limitation, not a completed buyer workflow.
- Confirmed Admin withdrawal now invokes the new `withdrawCatalogListing` callable. Backend-first deployment and a live moderation smoke test are required before deploying the dependent Admin client.
- Confirmed the store verification callable requires `initiatingUid` to match the signed-in user. Compatibility of currently distributed older clients, store credentials and real sandbox purchase/restore remains unverified.
- Rechecked Office HR/Operations management entry points and root user-write role gates. The owner decision is implemented, but deployed-rule enforcement and live session/role-change behavior still require smoke testing.
- Canonical KYC evidence reconciliation must be reviewed before stricter projection rollout; no production inventory or backfill was performed here.
- Camera/media/status upload, push delivery and signed store lifecycle testing remain missing evidence. Legacy architecture and bundle-size work are separately tracked debt, not automatically release-blocking defects.

This recheck used targeted source inspection and whitespace validation; it did not rerun every suite or perform a new device/build/deployment run. The most recent verified automated results remain Homeowner 163, Fabricator/Designer 315, Office 68, Admin 93, Functions 48 and nine emulator scripts passed. Existing Office analysis_options.yaml whitespace was excluded from the clean scoped diff check.

## September 10 Production Rollout Update

This record supersedes the deployment/authentication blockers above, but does not replace the remaining runtime release gates.

- Firebase reauthentication succeeded. The read-only production KYC inventory covered 65 users and 6 professional-role entries: 2 canonical approvals and no flagged legacy/canonical approval mismatches. No evidence migration or auto-approval was performed.
- Read-only staff preflight found 3 active managers with allowed CTO/admin/super admin roles.
- Deployed 28 affected functions, root Firestore and Storage rules, Admin Hosting and Office Suite Hosting. All selected functions report ACTIVE. New callable endpoints are in us-central1; the Play Pub/Sub handler is in us-east1.
- Backend deployment used an ignored isolated package of the current compiled modules to avoid an unrelated WHATCHIMP_WEBHOOK_SECRET manifest-resolution failure. That unrelated secret was not changed. A future full backend deploy still needs that configuration resolved.
- The existing FABRICATOR_APPLE_APP_ID default was retained, not independently confirmed against App Store Connect. Store console/IAM setup, signed sandbox purchase/restore/webhook delivery and manual-review alert routing remain required.
- Fresh Admin 93 tests, lint and release build passed; Office release web build passed. Both hosting releases returned HTTP 200 and matched the local Admin HTML/entry JavaScript and Office main.dart.js hashes.
- Unauthenticated requests to withdrawal, designer deletion, employee password change and purchase preparation returned HTTP 401 UNAUTHENTICATED. This proves rejection at the public boundary, not successful signed-in workflows.
- Root rules compiled and released with static warnings. Earlier emulator authorization tests remain the positive/negative role-policy evidence; live signed-in role and moderation smoke tests remain pending.
- No application-data migration, backfill, deletion, native build, store export, commit or push was performed. Firebase CLI configured one-day container artifact cleanup in us-east1, separate from application media/data retention.

Deployment is complete for this backend/web scope. Mobile-only fixes still require separately approved builds. Physical camera/media, push delivery, store lifecycle and live role/session QA prevent an unconditional production-readiness claim.
