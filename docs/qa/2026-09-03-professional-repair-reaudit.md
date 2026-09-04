# Professional Repair Re-Audit - 2026-09-03

## Verdict

**Release approval remains blocked.** All 12 earlier findings remain open after source reinspection. This pass adds one medium-priority markup finding: **4 high-priority and 9 medium-priority findings in total**.

Read the [initial audit](2026-09-03-professional-repair-audit.md) for the full descriptions and remediation guidance. This addendum records a fresh test run and additional evidence, not an implementation or deployment.

## Checkout And Scope

Audited `/Volumes/ExternalDisk/Development/Get-Estimates-main-sync-20260902`, HEAD `14d5cc08`, including existing uncommitted repairs. The configured sibling `Get-Estimates` checkout is at `d2e6f702` with different work; findings and tests here must not be attributed to that older checkout.

Scope remains the PDF-related professional repair and its connected Homeowner, Fabricator/Designer, Office and root Firebase flows. No whole-product or production-runtime certification is claimed. Codebase Memory tools were unavailable; targeted source tracing was used.

## Revalidated Findings

| ID | Priority | Current result |
| --- | --- | --- |
| A01 | High | UID-only description query denied again; authorized fully constrained query succeeds. Deletion uses the same defective query. |
| A02 | High | Changing a chat participant still exposes existing history to the replacement account. |
| A03 | High | Owner approval edits still succeed. New check: an owner can also create a draft already marked approved. |
| A04 | High | A stale project-array write still removes a newer remote project. |
| A05 | Medium | First-profile save race reproduced with successful non-racing and approved-profile-edit controls. |
| A06 | Medium | Compiled Designer projection still retains the old workspace avatar after root photo fields change. |
| A07 | Medium | A stale approved/complete but suspended public profile remains anonymously readable. |
| A08 | Medium | Now emulator-confirmed: 12 excluded records occupy the query limit; an eligible readable profile beyond them is absent from the displayed result. |
| A09 | Medium | Source still closes the project form and uploads assets before persisting the project. |
| A10 | Medium | Source still waits on unbounded description operations while saving disables editor controls. |
| A11 | Medium | Source still marks chat read once, displays unconditional blue receipts and scrolls on stream rebuilds. |
| A12 | Medium | Backfill still enumerates verification records only and reports counts rather than proposed changes. |

Eight distinct findings now have emulator evidence through nine adverse scenarios. The A03 create and update checks are two scenarios for one finding. A09-A12 remain source-traced rather than device-reproduced. A13 below is also source-traced.

## Additional Evidence

### A01 Expansion - Delete Design Also Fails

`apps/fabricator-app/lib/features/architect_workspace/data/architect_workspace_store.dart:560` performs the same UID-only `product_drafts` query before deletion. The visible delete action calls it at `apps/fabricator-app/lib/features/architect_workspace/presentation/pages/architect_design_library_page.dart:576`.

The read rules at `firestore.rules:1211` require role, ownerRole and type constraints. The emulator reproduced denial of that exact query. Fix both save and delete by carrying the draft ID and checking the authorized record, not just by correcting one callback.

Deletion also addresses only the first assetUrl and ignores Storage deletion errors at store lines 571-576. Once the query is repaired, multi-asset cleanup needs coverage; fixing the query alone does not establish complete media deletion.

### A03 Expansion - Forged Approval At Creation

The emulator accepted a new owner-authored architect_design draft with status approved and approvedBy office. Owner-create rules at `firestore.rules:1224` check ownership/type/nonempty description, but do not require pending status or prohibit moderation attribution.

Protect moderation on both create and update. This result establishes forged draft state, not automatic storefront publication.

### A05 Control Tests - Race Is Not A Generic Save Denial

The follow-up probe verified these three cases:

1. A private user-name update plus first public-profile creation with pending/false succeeds.
2. After an approved public projection is created between the client's missing-record read and its batch commit, the initialization batch is denied.
3. A private name update plus ordinary content edits to the approved public record succeeds when approval fields are omitted.

This isolates the read-then-create race in `apps/fabricator-app/lib/features/profile/data/datasources/profile_remote_datasource.dart:460`. Keep authoritative approval protected and remove competing initialization writes.

### A08 Stronger Evidence - Valid Directory Entry Hidden

The emulator was seeded with 12 approved/complete but suspended records followed by an eligible record. The app's approved/complete query with limit 12 succeeded. Applying the app's restriction filter returned zero visible records while a direct read of the later eligible profile succeeded.

This confirms the limit-before-filter defect at `apps/homeowner-app/lib/features/shell/data/support/homeowner_dashboard_support.dart:270`, under stale restricted data. Query authoritative eligibility or refill excluded pages.

## A13 - Designer Library Still Displays Raw Description Markup

**Priority: Medium. Evidence: source-traced.**

- The library passes `description` or `descriptionText` directly from Firestore at `apps/fabricator-app/lib/features/architect_workspace/presentation/pages/architect_design_library_page.dart:108`.
- The card uses a plain `Text(description)` at line 370.
- The preview uses the same raw string at line 454.
- No HTML normalization is applied on this path. A value such as `<p class="intro">Modern design</p>` will be presented as literal markup, unlike the normalized inspiration product-description path.

Fix: use the established description normalizer/plain-text presentation for cards and a safely formatted description for previews. Preserve the editable source separately where needed. Add raw HTML, escaped markup, Markdown and plain-text regression cases to the actual library path.

This is a display defect, not evidence that HTML scripts execute inside Flutter Text.

## Fresh Verification

- Homeowner: 129 Flutter tests passed.
- Fabricator, including Designer: 200 Flutter tests passed.
- Office Suite: 49 Flutter tests passed.
- All three apps: `flutter analyze --no-pub` passed with no issues.
- Functions: rebuilt TypeScript and all 7 tests passed.
- Committed Firestore/Storage security suite: fresh emulator run passed, exit code 0.
- Targeted demo-emulator checks: nine adverse scenarios reproduced; both added profile-save controls passed.

The additional probe is at `/tmp/ge-professional-audit-20260903.cjs`. It uses only `demo-get-estimates` and local fixtures. Existing test success does not invalidate the adverse cases; the tests lack those assertions.

No new production inventory, migration, APK or physical-device acceptance run was performed. Application source and Firebase policies remain untouched by this audit. Documentation whitespace validation passed with git diff --check.

## Recommended Order

1. Block mutable chat identities and forged draft approvals.
2. Repair both description save and delete authorization; add repository/rules integration tests.
3. Resolve project overwrite risk, public-profile races and avatar source mismatch.
4. Repair eligibility pagination, upload recovery, editor pending states, chat receipts and library markup.
5. Validate migration coverage, then run deployment and physical-device cross-app acceptance as a separate authorized task.
