# Professional Profile Repair QA And Rollout

## September 4 Superseding Release

The deeper September 4 repair supersedes the earlier owner-write, review and
deployment-order notes below. Backend Functions, indexes, final rules, Admin and
Office web are deployed. Production profile dry run/execution completed; the
follow-up dry run found zero differences. Mobile builds still need distribution.
See [the deployment record](../../../docs/qa/2026-09-04-production-deployment.md)
and [current QA checklist](../../../docs/qa/2026-09-04-deep-repair-checklist.md).
The remainder of this document records the earlier September 3 repair state.

## Scope

Implements the supplied 18-page report, dated session 2026-09-03. The report numbers are 01, 02, 03, 04, 06, 07, 08 and 09. Existing unrelated carousel/media work is not part of this repair.

## Findings And Changes

| Report | Cause and repair | Local evidence |
| --- | --- | --- |
| 01 | Directory reads an approved, complete public projection. Office now copies safe workspace identity fields and Designer terminology. New transactional triggers synchronize status changes and account restrictions. | Backend status-policy tests; rules approval/revocation checks; app analysis. |
| 02 | Detail models lacked verification markup. Added explicit verification state and accessible header badges; restricted users no longer get an enabled Fabricator projection. | Rules visibility tests; status-policy tests; app analysis. |
| 03 | Nonexistent Fabricator parents were unreadable and an atomic first message checked the pre-write parent. Corrected participant rules and added shared, actionable retry states for both chat screens. | First-message/history/read-receipt and cross-user denial rules tests; error-widget test. |
| 04 | Edit Profile wrote protected `email` and disallowed `about`; Designer routing used Fabricator labels. Added private `contactEmail`, Designer specialty with cache mapping, role-aware form, and atomic user/public identity write. | Owner-write/privilege-denial rules tests; profile Cubit and specialty cache tests. |
| 06 | Secondary OTP role `homeOwner` did not match the rules' lowercase role. Added compatible authorization and minimum marketplace validation. | Dual-role create succeeds; cross-owner/malformed writes denied; category mapping tests. |
| 07 | Workspace persistence swallowed denied writes and remote refresh could erase a local project list. Allowed only workspace content fields, surfaced sync failures and retained UID-scoped pending state across restart. | Workspace permission tests; project widget tests; manual code tracing. |
| 08 | Home reads the same workspace but always displayed Latest 2 and showed false empty states. Count now follows actual records; error/pending states are explicit. | Latest-project ordering and project widget tests. |
| 09 | Editor disposed its controller before sheet teardown and closed before persistence completed. Stateful controller lifecycle, awaited save, duplicate-submit lock and inline failure preserve text. | Failed-save/retry/slow-save widget test with no Flutter exception. |

## Verification

- `flutter analyze --no-pub`: Homeowner, Fabricator and Office Suite passed.
- Focused Fabricator workspace/profile tests: 17 passed.
- Focused Homeowner marketplace/dashboard/messaging tests: 8 passed.
- Functions TypeScript build and unit tests: 7 passed.
- Full committed Firestore/Storage rules emulator suite passed, including both conversation histories and cross-user denial.
- No production account approval, live message, marketplace post, deployment or APK export was performed in this task.
- Codebase Memory MCP was unavailable; targeted source tracing was used. No exhaustive repository-wide coverage claim is made.

## Compatibility And Limits

- Physical chat stores remain `fabricator_public_threads` and `architect_inquiries`. This repair does not migrate histories or remove Fabricator subscription-specific reply policy. Shared diagnostic UI is implemented, but a fully unified conversation backend/API is not. That report requirement remains a separate migration rather than silently risking existing histories.
- Legacy workspace ChangeNotifier and Office review screens remain in place for this scoped repair. Profile edits continue through Cubit/use-case/repository; a full migration of remaining legacy Firebase-bound screens is deferred.
- Pending projects stay in the existing UID-scoped local cache. This is not a multi-device conflict-resolution system; simultaneous project edits on two devices still use the existing whole-workspace contract.
- Local tests do not establish a production/device QA pass. Reopening descriptions, app restart recovery, actual push delivery, bid feed visibility and Office-to-mobile journeys require the updated deployed environment.

## Deployment Order

1. Deploy root Firestore rules; retain all unrelated existing rule changes after review.
2. Build Functions and deploy `syncDesignerPublicProjectionFromUser`, `syncDesignerPublicProjectionFromVerification`, `syncFabricatorPublicProjectionFromUser` and `syncFabricatorPublicProjectionFromVerification` from the root `getestimates-backend` codebase.
3. From `backend/firebase/functions`, run `node tools/backfill-professional-profiles.js` for a read-only verification-record inventory. Review the target project and record counts. Then run with `--execute` to rebuild projections from current authoritative data. The tool does not change private approvals and can be rerun.
4. Deploy the rebuilt Office Suite and distribute new Homeowner/Fabricator builds. Existing APKs do not contain these UI fixes.
5. Test approved, pending, rejected and suspended professionals; identity/specialty save and reload; both directions of chat and unread state; homeowner post to Fabricator feed; Designer project creation/restart; description failure/retry on a real device.

## Rollout Status

Not deployed. Backfill not run. Existing incomplete profiles remain excluded until their owners complete them. No approval is inferred or manufactured by migration.
