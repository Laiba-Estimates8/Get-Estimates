# Adversarial production audit — Fabricator and Designer

Date: 7 September 2026. Scope: the shared Fabricator/Designer Android app, its support and deletion backend, CI release gates, and the previously reported local verification results.

**Decision: HOLD production sign-off.** Ordinary test success is insufficient to close the issues below.

## Audit boundary

HEAD is `f5761de2268fac9836132df41c7f3895eb1f0286`, with pre-existing uncommitted admin, shared-rules and dependency work. This is not certification of a clean immutable release candidate. No application or backend behavior was changed by this audit. Production records, real messages and live account deletion were not used.

Graph discovery returned no indexed projects; direct source checks were used. The previous indexing attempt timed out. No graph completeness claim is made.

## Findings

### H1 — P1: Provider account deletion omits private support conversations

`backend/firebase/functions/src/account_deletion.ts:20` deletes support threads only through `homeownerId`, and line 129 additionally removes only `homeowner_support_{uid}`. Fabricator/Designer support uses `fabricator_support_{uid}` or `architect_support_{uid}` and the fields `fabricatorId`/`architectId` (`fabricator_support.ts:72–90`). These are absent from that deletion coverage.

**Risk:** Account deletion can complete while provider support roots and their message subcollections remain. This is separate from the explicit published-media retention policy; these private support rows are not that public-media inventory.

**Required correction:** Add both provider ownership fields and legacy deterministic support IDs to recursive deletion. Test both roles and dual-role accounts, preserving unrelated users' threads. If any support retention is intentional, define and enforce a documented retention/anonymization policy rather than silently leaving rows behind.

### H2 — P1: CI rules job cannot reproduce the locally repaired dependency setup

`.github/workflows/production-readiness.yml:73–93` checks out a fresh runner and installs only `backend/firebase/rules-tests`. That package's pretest invokes the sibling Functions TypeScript build. Functions dependencies are installed in the separate `security-and-web` job, which has a different filesystem; npm download caching does not supply a sibling node_modules tree.

**Risk:** The same missing Functions dependency failure can recur in a clean CI rules job even though this developer machine passes after npm ci.

**Required correction:** Install the locked Functions dependency tree in the firebase-rules job before its pretest. Verify the job from a clean runner. Also execute Functions unit tests in CI: the security-and-web job currently runs the Functions build but not its unit-test command.

### H3 — P2: Support stops returning new messages once history exceeds 200

`fabricator_support.ts:137–143` orders messages ascending and limits the result to 200, with no cursor. `sendFabricatorSupportMessage` writes later messages, while the app reloads the same callable (`messaging_remote_datasource.dart:226–270`).

**Risk:** A new message can be stored successfully but disappear from the displayed conversation after reload. Older histories hide the newest support replies.

**Required correction:** Load the latest page, present it chronologically and provide an older-history cursor. Test more than 200 rows and send/reload after reaching the limit.

### H4 — P2: Fetching support silently reopens a closed conversation

`getFabricatorSupportThread` calls `ensureSupportThread`, whose payload always sets `status: open`, then writes it even for an existing thread (`fabricator_support.ts:72–100, 131–136`). A fetch is therefore a state-changing operation.

**Risk:** Opening or polling support can undo a closed state without a new message or an explicit reopen action.

**Required correction:** Separate create-if-absent from reads. Restrict reopen transitions to deliberate, authorized actions and preserve existing thread metadata on fetch.

### H5 — P2: Dual-role Designer support is routed as Fabricator

`resolveProviderRole` checks Fabricator membership before Architect membership (`fabricator_support.ts:50–68`), ignoring the selected role. The callable receives no explicit role context from the current client.

**Risk:** An account with both roles, currently operating as Designer, is assigned a Fabricator support thread and requester label. This is not demonstrated cross-account disclosure, but it misclassifies the user's active role.

**Required correction:** Define whether provider support is intentionally unified or role-specific. For role-specific support, validate requested active role against server-side memberships and use that role consistently; test switching both directions.

## Release gates that remain unverified

- Original Fabricator release signing configuration is absent; fail-closed validation is not a signed-release build result.
- V2111 is disconnected. Release App Check, OTP completion, reconnect/offline recovery, notifications and real device UI were not exercised in this pass.
- The workflow's Android release packaging step targets Homeowner only (`production-readiness.yml:133–138`); Fabricator/Designer release packaging is not covered there.
- `scripts/production_certification.ps1` largely checks the presence of configured strings and files. It does not establish deployed rules, service settings, backup recovery, authorization correctness, signed artifacts, or production performance.
- No production load test, backup restore, iOS runtime check or live payment/message/account-deletion transaction was performed. These are unverified areas, not assumed passes or proven failures.

## Evidence and reproduction

The local-only probe is `output/hard-production-audit-2026-09-07/adversarial-probes.cjs`. It refuses to run without both Firestore and Storage emulator variables and stubs Auth deletion. It seeds 205 support messages, checks send/reload, closed status and dual-role routing, and then invokes the actual compiled scheduled deletion handler against an isolated test user. It also checks unauthenticated support rejection as a positive control.

Dynamic probe results: **one positive control passed and five scenario assertions failed**, reproducing H1, H3, H4 and H5. H2 is a source-confirmed CI configuration gap; a remote CI run was not performed.

- Unauthenticated support access was rejected.
- With 205 stored messages, the response returned messages 0 through 199; the newest five were absent.
- A newly sent message persisted but remained absent after reload.
- Reading a closed thread changed its status to open.
- A dual-role account with selectedRole architect received its Fabricator support thread.
- Scheduled deletion removed the test user document but retained both provider support roots and both private message documents (four documents total). Auth deletion was stubbed; this is not an end-to-end Firebase Authentication deletion test.

Evidence: `output/hard-production-audit-2026-09-07/results.json` and `adversarial.log`. The probe exited 1 because the assertions above failed, not because the harness failed. An emulator rules-runtime shutdown exception occurred after the completed assertions; it does not explain those application-level results. Functions TypeScript compilation completed without diagnostics.

Earlier baseline verification from the dependency repair: Functions build plus 31 unit tests passed; Flutter analysis and 249 tests passed; six configured security suites passed on isolated ports; final npm audit reported zero vulnerabilities. Those results are from the preceding run, not newly repeated in full here, and did not cover the new support scenarios.

## Release decision requirements

Close H1–H5 with focused regressions, fix the clean-runner dependency setup, obtain a signed release artifact and verify both roles on a connected test device. Freeze the candidate commit and repeat relevant tests against the exact candidate and deployed backend configuration before approval.
