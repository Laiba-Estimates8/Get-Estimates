# Deep Repair Checklist And QA - 2026-09-04

## Scope And Verdict

Checkout: `/Volumes/ExternalDisk/Development/Get-Estimates-main-sync-20260902`, branch `main`, base commit `14d5cc08`.
Existing work was preserved. The older sibling checkout was not modified.

This is an implementation and local QA pass on the professional repair findings,
not a whole-product production certification. The repair pass was followed by the
user-authorized backend/web deployment, profile migration, commit and push recorded
in [the production deployment report](2026-09-04-production-deployment.md).
No new mobile APK/IPA was exported during that initial deployment. The subsequent
mobile builds and backend follow-up are recorded in the
[completion receipt](2026-09-04-completion-rollout.md).

## Repair Checklist

[x] means the code change is implemented, not that all device acceptance has passed.

- [x] A01: Description save/delete use the draft document ID, not an unauthorized UID-only query or Storage-path matching.
- [x] A02: Fabricator conversation participant IDs are immutable; creation binds the deterministic thread ID to its participants.
- [x] A03: Draft owners cannot submit approval metadata, self-approve, or edit/delete published records.
- [x] A04: New project identities, serial snapshot writes, revision-checked transactions and version-specific acknowledgements prevent silent stale project overwrites.
- [x] A05: Designer profile, identity and verification clients no longer race the server-owned public projection.
- [x] A06: Public Designer avatars use canonical root photo fields; explicit removals do not restore a legacy image. Fabricator removal also drops the old public photo.
- [x] A07: Public Designer reads require approved account status as well as verification/profile completion.
- [x] A08: Homeowner directory filters account status before the result limit; the root composite index is updated.
- [x] A09: Project form stays open on failure, retains fields/assets, cancels timed-out uploads and attempts partial-upload cleanup.
- [x] A10: Description confirmation times out without discarding text or claiming a queued write was cancelled.
- [x] A11: Both chat views update read state on new messages, use peer read timestamps for blue receipts and preserve scroll position when reading older messages.
- [x] A12: Backfill scans user identities, verification and public collections; dry run invokes the actual projection builder and reports changed fields without writes.
- [x] A13: Designer library cards/previews normalize HTML and escaped markup into readable text.
- [x] B01: Pending/approved KYC cannot be owner-edited; credential objects cannot be overwritten. Office review records the reviewed revision and path.
- [x] B02: Rejected KYC can submit a new pending revision, clearing stale review metadata in a transaction.
- [x] B03: Client hard deletion of inquiry parents is denied, preventing delete/recreate history disclosure.
- [x] B04: New publications retain an approved owner record linked to the canonical product; the library opens its current original images/description. Rejected designs have a visible tab.
- [x] B05: Publishing is transactional/idempotent with a deterministic product ID; repeated/concurrent actions cannot create two products. Both current and legacy draft collections preserve the canonical link and deny published-owner edits/deletes.
- [x] B06: Designer identity fields are saved atomically as a nested workspace map, not literal dotted top-level keys.
- [x] B07: Upload/persistence continuations are bound to the initiating UID and session generation; remote writes use immutable snapshots.
- [x] Additional: Purchase entitlements are server-write-only; legacy client purchase sync jobs are cancelled and remote purchases replace pending local state.
- [x] Additional: Trial dates use Firebase Auth creation time, not an editable Firestore date; owner creation dates are constrained to server time.
- [x] Additional: Payment proof upload is immutable, owner deletion is blocked after submission, and approval revalidates the proof.
- [x] Additional: Restricted professionals cannot send replies using an otherwise active subscription.
- [x] Additional: Scheduled deletion includes private Designer verification, subscriptions, inquiries/messages, drafts and credential/portfolio/project storage.
- [x] Cleanup: Removed the unused single-image design uploader and silent draft-write helper.
- [x] Cleanup: Extracted Office review persistence from the screen into a transactional data service.

## Automated QA

| Gate | Result | Evidence |
| --- | --- | --- |
| Root Firestore/Storage baseline | PASS | security-rules.test.js |
| Conversation, KYC, ownership, visibility, revisions | PASS | professional-regressions.test.js |
| Concurrent Admin publish and retry | PASS, current and legacy drafts | publishing-regressions.test.js; actual Admin function with isolated taxonomy helpers |
| Avatar/projection and migration dry run | PASS | projection-regressions.test.js; compiled Functions and actual migration script |
| Trial, payment approval and account deletion | PASS | lifecycle-regressions.test.js; Auth metadata/deletion stubbed, Firestore/Storage emulated |
| Fabricator/Designer Flutter tests | PASS: 203 | full flutter test --no-pub |
| Homeowner Flutter tests | PASS: 129 | full flutter test --no-pub |
| Office Flutter tests | PASS: 49 | full flutter test --no-pub |
| Flutter analysis | PASS: no issues in all three apps | flutter analyze --no-pub |
| Functions TypeScript/unit tests | PASS: 7 | npm test |
| Admin tests | PASS: 71 | npm test |
| Admin production build | PASS with bundle-size warning | npm run build |
| Whitespace check | PASS | git diff --check |

All five emulator scripts passed together on the final rules, with the Functions
TypeScript build included in pretest. These are 381 Flutter test cases, 7 backend
unit tests and 71 Admin unit tests, plus the emulator regression scripts; they
are not a count of production user journeys. The last Dart edits only added
lint-required braces and were followed by a clean Fabricator analyzer run.

### Reproducible Commands

Run from the main-sync checkout:

- Each of `apps/fabricator-app`, `apps/homeowner-app`, `apps/office_suite`: `flutter test --no-pub` and `flutter analyze --no-pub`.
- `backend/firebase/functions`: `npm test`.
- `apps/admin-panel`: `npm test` and `npm run build`.
- `backend/firebase/rules-tests`: `npm test` with Java 21. The package script uses root `firebase.rules-test.json`, project `demo-get-estimates`, and Firestore/Storage emulators.
- Root: `git diff --check`.

Local evidence logs are in `/tmp/ge-*-qa-20260904.log`,
`/tmp/ge-*-analyze-20260904.log`, `/tmp/ge-admin-build-20260904.log`,
and the final combined emulator log `/tmp/ge-rules-qa-20260904-final.log`.
The final Fabricator analyzer output was observed directly; its earlier log
contains the three now-corrected style infos.

The first new privacy test failed against the original rules, reproducing
participant substitution. A later run caught Storage upload-overwrite behavior:
the immutable create rule needed an explicit `resource == null` check. Both were
corrected and retested. Permission-denied logs are expected for negative cases.

## Outstanding Acceptance And Limitations

- [x] Deploy root indexes, 13 affected Functions, final rules, Admin Panel and Office Suite web; verify active Functions and live rule content.
- [x] Run the production profile migration dry run, execute reviewed repairs and verify zero remaining projection differences.
- [x] Export new Homeowner and Fabricator/Designer debug APKs and install both on Medium_Phone_QA. Older clients can be denied by the new rules; physical-phone/store distribution remains separate.
- [x] Audit historical publication ownership links: September 4 live scan found no eligible Designer publications. An opt-in recovery tool now exists; no backfill writes were needed.
- [x] Add a user-facing multi-device conflict resolution flow: explicit device/cloud choices with revision checks and local backup. Automated tests pass; real two-device acceptance remains outstanding.
- [x] Implement restart-durable Designer uploads: app-managed asset copies, persisted outbox, owner/session isolation, immutable server receipts and retry/discard UI. Automated restart/replay cases pass.
- [ ] Verify app-kill/restart during multi-file upload, account switch during upload, and local project edit retries on physical devices.
- [x] Add scheduled cleanup for orphaned unsubmitted KYC uploads. Leased uploads expire after 24 hours; attached/reviewed and legacy evidence is not collected. Late-upload tombstones and generation preconditions are tested.
- [ ] Exercise OTP/new Designer completion, rejection/resubmission, Office stale-review denial, published-product navigation, avatar removal and two-device read receipts on real devices.
- [x] Audit existing payment requests against the proof contract: September 4 live scan found zero requests. No automatic approvals or financial mutations were performed.
- [x] Investigate the one historical trial-anchor mismatch: a 1.134-second legacy timestamp difference exceeded the audit tolerance; initialization event and trial dates agree. No financial mutation was warranted or performed.
- [x] Confirm and deploy retention policy: retain all published Designer media for manual review. Private review inventories, conservative legacy media preservation and revision/idempotency-checked operator acknowledgement are implemented. Canonical products/purchaser references remain unchanged; release/anonymization requires manual review.
- [ ] Profile physical-device scrolling, frame times and network behavior. Unit tests are not proof of production performance.
- [ ] Address the Admin bundle-size warning separately.

## Architecture And Coverage

Codebase Memory MCP was not available in the enabled tool inventory. Targeted
source/call-site tracing and executable regression tests were used; exhaustive
graph coverage is not claimed.

This repair retains the existing Designer ChangeNotifier/compatibility store and
legacy chat rendering structure. New review persistence is in the data layer.
Full migration of the legacy compatibility store remains follow-up work. New
restart-durable uploads use a repository, use cases and Cubit.
The follow-up conflict-resolution UI uses a repository contract, use cases and
Cubit, while preserving the existing compatibility store.

## Rollout Notes

All Firebase policy changes are root-owned. This is a coordinated release:
older clients that write public projections, unversioned project arrays or KYC
records directly can be denied by the final rules. Test the migrated staging
journeys first. Do not deploy only the new rules and call the work complete.
