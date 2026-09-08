# Fabricator and Designer production audit — 7 September 2026

**Decision: HOLD release.** The shared Android app is not production-sign-off ready on the evidence available in this audit.

## Scope and evidence

- Both roles run in `apps/fabricator-app`, Android package `app.getestimates.fb`, version `1.0.829+3`.
- Source baseline: `a88fe766843fce018cbd4615fabde199d9e977ac` plus the current working tree. Other work is present in the repository; this is not a clean release checkout.
- Reviewed Android release configuration, App Check startup, Designer project/design persistence, role boundaries, project/portfolio search, AI descriptions, preview rendering, shared projection and relevant rules.
- Executed full Flutter analysis and unit/widget suite, shared backend tests, a release bundle build attempt, and a focused preview retest. Emulator rule validation is recorded separately below.
- No app/backend behavior was changed for this audit. No production records, permissions, messages, payments, or OTP requests were changed or sent.
- The graph server listed no indexed projects. Indexing timed out after 300 seconds; source inspection supplied the evidence. This is a bounded production-readiness audit, not exhaustive security certification.

## Findings

### P1 — Retrying a new design after workspace-sync failure can duplicate a committed draft

**Impact:** A designer can see an upload failure even though the design already exists in the admin review queue; pressing retry creates another draft and uploads the same photos again.

**Source evidence:** `architect_workspace_store.dart:508` allocates `.doc(documentId)`. New submissions have no document ID (`design_upload_cubit.dart:116`). The store commits the draft at line 632, then calls `_persist()` at line 652. Workspace persistence rethrows a sync error at line 905. The Cubit reports the upload as failed and offers retry at lines 133–139 without retaining the committed draft ID. New media paths also use timestamps at lines 554–556.

**Trigger:** Draft write succeeds, subsequent workspace sync fails (for example, revision conflict or network loss), and the user retries the unchanged form. This is a source-confirmed failure sequence; it was not injected into a real customer's cloud data.

**Required correction:** Assign and durably retain one submission ID before upload, reuse it across retries, and separate confirmed draft success from ancillary workspace sync. Reuse completed media uploads. Test a failure after the draft commit and prove that retry leaves exactly one draft.

### Release blocker — Production signing is unavailable in this checkout

`flutter build appbundle --release --no-pub` failed at `android/app/build.gradle.kts:33` because `android/key.properties` and its configured upload keystore are unavailable. This is a correct fail-closed safeguard, not a reason to use debug signing for production.

**Required correction:** Supply the authorized release signing configuration, build the signed bundle, and test the Play-distributed build. A working debug APK does not verify release App Check, installation continuity, shrinking, or store signing.

### P2 — AI is offered in release builds but cannot work there

The description AI button is rendered without a release availability gate (`architect_description_ai_button.dart:120–144`; project form at `architect_projects_page.dart:489`). Its default repository explicitly throws when `!kDebugMode` (`ollama_image_analysis_repository.dart:20–24`) and otherwise targets this PC through loopback/USB.

**Impact:** Production users can press AI and receive a development-only failure. Local CPU inference has also timed out in this session's earlier runtime checks; no successful final-configuration production inference was established.

**Required correction:** Hide/disable this development feature in production until a supported hosted service is configured, or clearly gate it by backend capability. Preserve explicit review before applying generated text.

### P2 — Designer project and portfolio search/filter controls are decorative

`ArchitectWorkspaceSearch` (`architect_motion.dart:298–324`) contains a TextField with no controller/callback and a noninteractive tune icon. My Projects uses it at `architect_projects_page.dart:75`, while `_filteredProjects` at lines 114–122 only filters status. Portfolio Studio uses the same widget at lines 60 and 76.

**Impact:** Typing a project or portfolio name does not narrow results, and the apparent filter button cannot be used.

**Required correction:** Connect search state and a working filter action to the lists, or remove unavailable controls. Verify title/location searches, clearing the query, and status-tab interactions.

### P2 — Full Flutter test gate is red because a preview assertion is stale

The full run finished with **246 passed, 1 failed**. The same failure reproduced in an isolated rerun (**1 passed, 1 failed**): `design_preview_test.dart:52` expects `SelectableText`, while `ArchitectDescriptionText` currently renders `Text`/`Text.rich`.

This does **not** prove a preview crash or missing description. It does mean the current regression gate cannot pass and no longer tests the intended renderer correctly.

**Required correction:** Test visible description content, scrolling to its end and rich formatting rather than the old widget class. If text selection remains a product requirement, restore and test it explicitly.

## Checks completed

| Check | Result |
|---|---|
| Full Flutter analysis | PASS, no issues |
| Full Fabricator/Designer unit and widget suite | 246 passed, 1 failed |
| Preview test isolated rerun | 1 passed, same 1 failed |
| Shared Firebase functions TypeScript build/tests | PASS, 27 tests |
| Signed release bundle | BLOCKED by missing signing configuration |
| Firestore/Storage emulator rules | PASS: all eight security/regression scripts, exit 0 |
| Fresh phone launch and smoke checks | BLOCKED: V2111 was not connected when checked |
| Live production rules, indexes and App Check settings | Not independently verified in this audit |

Evidence logs are in `output/production-audit-2026-09-07/`: `analyze.log`, `tests.log`, `preview-retest.log`, `backend-tests.log`, `release-build.log`, and rules-run logs.

The final rules run used isolated local ports after initial startup/port failures. It covered security rules, professional access, publishing, projections, lifecycle, Designer KYC cleanup, project saving and full design editing. `rules-isolated.log:235` confirms successful script exit. A Java runtime warning occurred during emulator shutdown after the tests passed; production services were not involved. Graph coverage lookup also timed out, so no graph completeness claim is made.

## Positive source checks and limits

- Release App Check selects Android Play Integrity and Apple App Attest with DeviceCheck fallback. Debug providers are gated by `kDebugMode` (`core/services/firebase_app_bootstrap.dart:70–85`). Live release attestation remains untested.
- Project uploads use account checks, a transaction and immutable owner-scoped receipts (`data/project_upload_repository.dart:363–405`). Root rules restrict receipt creation and prohibit updates/deletes (`firestore.rules:1203`). These protections are separate from the new-design retry issue above.
- Workspace persistence has account-scoped recovery state and revision conflict detection; this is materially better than silent cloud-save failure. Reinstall recovery and two-device conflict handling still need live smoke tests.
- The Designer public projection copies the existing project array, including uploaded asset URLs (`backend/firebase/functions/src/designer_public_projection.ts:40–42`). Public reads require approved/complete profiles in root rules. The Homeowner thumbnail consumer fix was built earlier but could not be installed because that separate app's signing certificate differed.
- Rich descriptions render a supported subset of text formatting and ignore script/iframe/media elements; the renderer does not execute HTML.
- “Let's Calculate” is intentionally marked coming soon in both roles. Exclude it from any claim that all estimate tools are available.

## Required final production verification

1. Resolve the findings and obtain a green regression run and signed release artifact.
2. On a connected phone with the release/Play build: verify OTP request and completion for both roles, expired/resend handling, sign-out and account switching, and release App Check.
3. Verify Fabricator bid access, subscriptions/payment-proof submission, message send/receive, unread state, notifications and account deletion with controlled accounts. These were not live transactions in this audit.
4. Verify Designer multi-image submission/edit, admin approval visibility, project Active/Pending/Closed persistence, offline retry/restart, preview/edit/delete, and public profile thumbnails. Inject failures only against controlled test accounts.
5. Verify deployed rule/index/function versions and unauthorized cross-account operations. Passing local tests does not establish what is deployed.
6. Check small-screen scrolling, keyboard overlap, font scaling, denied permissions, Android background/restart behavior and accessibility. iOS was not built or exercised on this Windows host.

No production-ready declaration should be based solely on the passing analysis or debug builds.
