# Professional Repair Audit - 2026-09-03

## Verdict

**Do not sign off this repair for production yet.** There are four high-priority findings and eight medium-priority findings. Seven were reproduced against the local Firebase emulator; the others are source-traced risks requiring regression coverage.

This audit follows the professional-profile PDF repair. It covers Designer workspace/profile saves, Homeowner professional discovery and messaging, Office approval propagation, and their shared Firestore contracts. It is not a claim that every feature of every app has been audited.

Application code, Firebase rules, production data and deployments were not changed during this audit. Existing uncommitted implementation changes were preserved. Only this report and audit changelog entries were added.

## High Priority

### A01 - Designer description saving still fails authorization

- Evidence: **emulator reproduced**. The UID-only product-draft query is denied; the same query with the required role, ownerRole and type constraints succeeds.
- Source: `apps/fabricator-app/lib/features/architect_workspace/data/architect_workspace_store.dart:538`; `firestore.rules:1211`. The library's query already applies those constraints at `architect_design_library_page.dart:42`.
- Impact: fixing the editor lifecycle did not fix the actual backend save. A normal Designer cannot complete this description-save path.
- Fix: carry the draft document ID into the editor and update that authorized document, or use the exact rule-compatible query. Avoid matching records by asset path, which can match multiple drafts.
- Acceptance: run a real repository/rules test for owned draft saves, duplicate asset paths, and cross-user denial. A mocked successful save callback is insufficient.

### A02 - Chat participant changes expose existing private history

- Evidence: **emulator reproduced**. A homeowner changes the existing thread's fabricatorId and participants; the replacement participant can then read the original messages.
- Source: `firestore.rules:2078` permits thread updates without participant identity immutability; message reads at `firestore.rules:2096` trust the current parent thread.
- Impact: the original other participant's private messages can be disclosed to another account.
- Fix: make participant IDs and thread identity immutable, validate canonical identity at creation, and allow-list mutable metadata fields. Keep authorized messaging functional.
- Acceptance: negative tests for participant substitution, owner substitution and history reads by outsiders, alongside valid create/send/read flows.
- Attribution: this is an existing rule gap found while auditing the repair, not a claim that the repair introduced it.

### A03 - Designers can self-approve their draft records

- Evidence: **emulator reproduced**. An owner changes status to approved and approvedBy to an office identifier.
- Source: `firestore.rules:1236` checks ownership and role/type but does not protect moderation fields on owner updates.
- Impact: approval state and attribution can be forged; the design library uses draft status for its approved view. This test does not establish that the forged draft automatically becomes a published storefront product.
- Fix: restrict owners to an explicit set of editable content fields. Protect moderation status, attribution and publication metadata with office/server authorization.
- Acceptance: test owner content edits, denied owner moderation edits, and authorized office review transitions.

### A04 - A stale workspace save deletes newer projects

- Evidence: **emulator reproduced**. After a stale read of project A, another writer adds B; saving the stale array plus C removes B.
- Source: `apps/fabricator-app/lib/features/architect_workspace/data/architect_workspace_store.dart:847` writes the whole projects array without revision checking. Project models at line 50 have no stable document identity.
- Impact: multi-device edits or delayed retries silently overwrite newer project data. Local pending-state recovery does not resolve conflicts.
- Fix: use stable project IDs and independently persisted project records, or transactional revision checks with conflict handling. Acknowledgements must clear only the operation/version actually confirmed, not the global pending flag at line 750.
- Acceptance: concurrent devices, delayed acknowledgements, failed retry after a newer edit, and restart recovery must preserve all accepted projects.

## Medium Priority

### A05 - Public-profile creation races server projection

- Evidence: **emulator reproduced**. The client reads a missing profile, the server creates an approved projection, then the client's initialization batch tries to write pending/false. Rules deny the entire batch, including the valid private profile update.
- Source: `apps/fabricator-app/lib/features/profile/data/datasources/profile_remote_datasource.dart:460`; `backend/firebase/functions/src/designer_public_projection.ts:10`. Another client initialization exists in the workspace store around line 875.
- Fix: prefer one server-owned public projection with owner edits confined to private source data. Otherwise use transactional initialization that cannot overwrite authoritative review fields. Do not weaken approval rules to resolve this race.
- Acceptance: interleave first profile save with Office approval/server projection.

### A06 - Designer avatar edits and public avatars use different fields

- Evidence: **emulator reproduced using the compiled projection function**. Updating users.photoUrl while retaining an older workspace photo projects the old photo.
- Source: `profile_remote_datasource.dart:524` writes root photo fields; `designer_public_projection.ts:32` copies architectWorkspace.profilePhotoUrl; `architect_workspace_store.dart:832` and `architect_profile_page.dart:118` read the workspace photo.
- Impact: a successful photo upload may not change the Designer/public avatar. Removing root photo fields also leaves the nested photo behind.
- Fix: define one canonical photo source and align editor, cache, workspace, removal and public projection.
- Acceptance: upload, replacement and removal must agree in the owner app and Homeowner public profile.

### A07 - Suspended profiles can remain publicly readable

- Evidence: **emulator reproduced** for an approved, complete profile with accountStatus suspended. Public read rules ignore accountStatus.
- Source: `firestore.rules:1473`; Homeowner badge checks at `apps/homeowner-app/lib/features/architects/presentation/pages/homeowner_architect_profile_page.dart:156`; directory checks at `apps/homeowner-app/lib/features/shell/data/support/homeowner_dashboard_support.dart:291`; server policy at `backend/firebase/functions/src/professional_visibility.ts:1`.
- Impact: public reads, badges, directory filters and server policy disagree on restricted states. Async projection does not provide a synchronous authorization guarantee for a stale public record.
- Fix: align authoritative eligibility, rules, queries and badges; reconcile existing records and normalize state values.
- Acceptance: cover suspended, disabled, rejected, pending_deletion, deleted and verification_rejected states, including projection delay.

### A08 - Directory limits can hide eligible Designers

- Evidence: **source-traced**. Directory queries limit to 12 or 100 before applying client-side restriction filtering.
- Source: `apps/homeowner-app/lib/features/shell/data/support/homeowner_dashboard_support.dart:270`.
- Impact: invalid/stale profiles occupying the limited result window can yield an empty directory even when later eligible records exist.
- Fix: query server-authoritative eligibility or refill pages after filtering with a cursor. Include legacy-data reconciliation.
- Acceptance: populate the first result window with excluded records and verify later eligible profiles appear.

### A09 - Project upload failure loses unsaved form content

- Evidence: **source-traced**. The form closes before asset upload; the project is added to local persisted state only after uploads finish.
- Source: `apps/fabricator-app/lib/features/architect_workspace/presentation/pages/architect_projects_page.dart:88`; `architect_workspace_store.dart:323`.
- Impact: a failed upload leaves no durable pending project and can strand earlier successful uploads.
- Fix: persist the form and staged asset references before network work, or keep the editor open until durable acceptance; resume or clean partial uploads.
- Acceptance: fail the second asset upload, restart the app, and recover the original form and assets without duplicate publication.

### A10 - Description saving can leave an indefinitely blocked editor

- Evidence: **source-traced**, not a physical-device offline reproduction.
- Source: `apps/fabricator-app/lib/features/architect_workspace/presentation/pages/architect_action_sheets.dart:131` awaits the callback while disabling controls/back navigation. The Firestore operations at `architect_workspace_store.dart:538` have no bounded UI confirmation path.
- Impact: an offline/pending operation can leave saving active with no usable recovery.
- Fix: provide a bounded confirmation state and durable retry or an exit path that preserves text. A UI timeout must not imply that a queued Firestore write was cancelled.
- Acceptance: offline save, connectivity loss during save, navigation away and later acknowledgement.

### A11 - Designer chat read status and scrolling are misleading

- Evidence: **source-traced**.
- Source: `apps/homeowner-app/lib/features/messaging/presentation/pages/homeowner_architect_chat_page.dart:81` marks read once; line 386 displays blue double checks for every own message; line 225 schedules bottom scrolling on rebuilds.
- Impact: incoming messages while the page remains open may stay unread, sent messages appear read without peer evidence, and incoming updates can interrupt reading older history.
- Fix: derive receipts from peer read timestamps, update current-user read state for incoming messages, and scroll only when near the bottom or after an intentional own send.
- Acceptance: two accounts, incoming messages on an open thread, unread counters, actual peer reads, and reading earlier messages while new ones arrive.
- Remaining architecture work: Designer and Fabricator conversation storage is still not fully consolidated.

### A12 - Backfill dry run is not a migration validation

- Evidence: **source-traced**; production migration was not run.
- Source: `backend/firebase/functions/tools/backfill-professional-profiles.js:12`.
- Impact: the script enumerates verification records and its dry run reports counts, not proposed profile changes. Legacy user/public profiles lacking verification records are skipped; a successful run does not establish complete repair or correct visibility.
- Fix: inventory all supported legacy identities, generate reviewable proposed changes and eligibility counts, report skips explicitly, and validate the resulting public/private consistency.
- Acceptance: fixtures for legacy records without verification documents, missing users, incomplete profiles and restricted accounts; reviewed dry run and post-migration comparison.

## Verification Performed

| Check | Result |
| --- | --- |
| Fabricator full Flutter suite | 200 passed |
| Homeowner full Flutter suite | 129 passed |
| Office Suite full Flutter suite | 49 passed |
| flutter analyze --no-pub, all three apps | No issues |
| Functions npm test | 7 passed |
| Committed Firestore/Storage security suite | Passed |
| Additional targeted emulator probes | Seven defects reproduced |
| Read-only live Functions inventory | Unavailable; command exited 1 |

The passing existing suites do not cover the failing contracts above. The audit probes intentionally assert the currently defective behavior; their successful execution is evidence of defects, not successful product QA.

Probe source: `/tmp/ge-professional-audit-20260903.cjs`. It ran only against `demo-get-estimates` with local test accounts and root rules. It also invoked the compiled Designer projection against emulator data. No production write was performed.

Source exploration used targeted searches and call-site tracing. Codebase Memory MCP was unavailable, so exhaustive graph/index coverage is not claimed. The inspected checkout was `/Volumes/ExternalDisk/Development/Get-Estimates-main-sync-20260902`, including its existing uncommitted repair.

No new physical-device cross-app acceptance run, live deployment confirmation, production data scan or store submission validation was completed in this audit.

## Required Next Steps

1. Close chat identity and draft moderation permission gaps; add negative rules tests.
2. Repair the real description-save repository path and pending-save recovery.
3. Resolve workspace conflict loss and public-profile creation/photo-source conflicts.
4. Align eligibility rules, queries and Office propagation; validate a comprehensive migration dry run.
5. Fix project upload recovery and conversation receipt/scroll behavior.
6. Rerun all suites plus regression tests for every finding. Then stage deployment and run real-device Homeowner-to-Designer/Fabricator and Office approval journeys.

The prior repair changelog describes implemented changes, not complete end-to-end success. This audit records the remaining release blockers and supersedes any inference that passing the earlier scoped tests constitutes production QA approval.
