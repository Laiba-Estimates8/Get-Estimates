# Fabricator and Designer production recheck — 7 September 2026

This recheck follows `fabricator-designer-production-audit-2026-09-07.md` and records remediation rather than replacing the original evidence.

## Current decision

**Release remains on hold for external release verification.** The reported code defects have been addressed. The existing release signing configuration is still absent and V2111 is disconnected. No replacement signing key was generated and no installed app was removed.

## Remediation

| Original finding | Change | Verification |
|---|---|---|
| Duplicate new-design retries after workspace sync failure | Owner-scoped local submission journal preserves one draft ID; new submissions preflight that ID, reuse uploaded media paths and commit transactionally. Workspace sync errors no longer turn an already committed draft into an upload failure. | Journal restart/retry test and full Flutter suite pass; Firestore replay test added. |
| Release AI button cannot work | Local-only AI button is omitted outside debug builds. Existing local inference limitation remains; no hosted AI is claimed. | Full analysis and widget suite pass; signed release still needs verification. |
| Project/portfolio search does not filter | Queries now filter project title/location/description and portfolio title/detail/filename. Inactive tune icons removed; project status tabs remain filters. | Dedicated search/status regression test added. |
| Preview regression assertion stale | Tests now inspect description content and scroll its bottom into the viewport instead of requiring an obsolete SelectableText widget. | Full Flutter suite passes. |
| Missing release signing and disconnected device | Rechecked; still absent/disconnected. User asked to reconnect phone and provide the original signing configuration location. | External blockers remain. |

## Repeat checks

- Full Flutter analysis: **PASS, no issues**.
- Full Flutter suite: **248 passed, zero failed**.
- Dedicated search tests: **2 passed** (search/status interaction and layout).
- Nine Firestore/Storage security-regression scripts: **PASS, exit 0**, including the new stable-design-retry and privacy tests. A runtime warning during emulator shutdown did not fail the test script.
- Android debug rebuild: **PASS, exit 0**. APK at `apps/fabricator-app/build/app/outputs/flutter-apk/app-debug.apk`; not installed because the phone is disconnected and prerequisite production rules deployment awaits approval.
- Signed release bundle/device installation: blocked by unavailable original signing configuration and disconnected phone.
- Live deployed release App Check, OTP, chat, payment and production-account operations: not re-executed. Previous debug behavior is not release proof.

Logs are under `output/production-audit-2026-09-07/`, prefixed `recheck-`, plus `search-test.log`.

## Shared backend impact

Root `firestore.rules` permits authenticated reads of a draft ID that does not exist, allowing retry preflight and transactional first creation. Existing drafts retain owner/staff read restrictions. A dedicated emulator regression verifies unauthenticated missing-ID reads and other-account existing-draft reads remain denied.

**Deployment is pending approval.** Automatic approval review rejected `firebase deploy --only firestore:rules --project get-estimates-pk` because explicit production access-policy deployment permission was not present. The user has been asked to approve this exact tested change. No workaround or deployment was performed. Deploy the rules before installing the updated upload flow.

No admin panel source, shared collection names, approval state, deployed data or production customer content changed. The storage path remains under the existing owner-scoped `architect_designs/{uid}/` prefix. New submissions use stable child paths; existing design edits preserve their prior flow. The local journal is not a complete offline form/photo outbox: reopening a wholly new form with different file paths creates a new submission intent.

## Remaining sign-off requirements

Provide the authorized Fabricator release keystore/configuration, reconnect a test phone, build and install the signed release through the intended distribution path, then verify both roles' OTP, account switching, uploads, messages, notifications and payment flows. Verify deployed backend versions and release App Check. No production-ready claim is made until these checks pass.
