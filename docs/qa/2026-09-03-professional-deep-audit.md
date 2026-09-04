# Professional Workflow Deep Audit - 2026-09-03

## Verdict

**Not ready for production sign-off.** This deeper pass found seven additional findings: six reproduced against local Firebase emulators and one source-traced account-switching risk. Five are high priority and two are medium priority.

These are additional to the 13 open findings in the [re-audit](2026-09-03-professional-repair-reaudit.md) and [initial audit](2026-09-03-professional-repair-audit.md). They are not fixes or a claim that the earlier issues have been resolved. Taken together, the reports track 20 findings; some share remediation work, but concern distinct failing paths.

Scope: Designer onboarding, KYC review and resubmission, credential Storage, Homeowner/Designer conversation authorization, Admin publishing and the Designer library, and asynchronous account switching. Homeowner and Fabricator are affected through their shared backend and the Designer role within Fabricator. This is not an exhaustive audit of every category's estimator or every production record.

## High-Priority Findings

### B01 - Approved KYC And Its Evidence Can Be Replaced Without Review

**Evidence: Firestore and Storage emulator reproduced.**

An owner changed registrationNumber, credentialStoragePath and reviewedByUid on an approved architect_verification record while retaining status approved. The same owner could overwrite the already-reviewed credential object in Storage.

Sources:

- `firestore.rules:1455`: owner updates require unchanged status but do not protect approved identity fields or reviewer attribution.
- `storage.rules:524`: owner create/update applies to credential objects without an immutable revision or review-state restriction.
- `apps/office_suite/lib/modules/architects/screens/architects_screen.dart:184`: Office approval records the status and reviewer on that mutable document.

Impact: an approved badge can outlive the exact identity and evidence reviewed by Office. This is not merely a label-edit issue.

Fix: separate editable submissions from immutable reviewed revisions. Protect reviewer fields server-side. Changes to approved identity/evidence must create a new review revision, not silently retain approval. Use immutable credential object versions and retain the reviewed version for audit.

Acceptance: owner edits to reviewed records and objects are denied; corrected submissions enter review; Office approval references the precise immutable revision.

### B03 - Deleting And Recreating A Designer Inquiry Exposes Old History

**Evidence: Firestore emulator reproduced with negative controls.**

Directly changing architectUid was denied, and the replacement account initially could not read the messages. The homeowner then deleted the parent inquiry and recreated the same document ID with another architectUid. The replacement account could read the surviving original messages.

Sources:

- `firestore.rules:1320`: inquiry creation accepts caller-owned homeownerUid and an arbitrary architectUid without binding the document ID to immutable participants.
- `firestore.rules:1393`: the homeowner can delete the parent.
- `firestore.rules:1403`: message access depends on the current parent, while deleting that parent does not remove its subcollection.

Impact: existing Designer messages can be disclosed to another account despite the update-time participant immutability checks. This is separate from A02, which affects Fabricator public threads via direct updates.

Fix: disallow client hard deletion of conversation parents; use participant-scoped hiding/tombstones. Bind identity at creation and preserve it permanently. Any hard-delete service must handle child messages and prevent unsafe identity reuse.

Acceptance: test direct updates, delete/recreate attempts, orphaned histories and authorized conversation hiding.

### B02 - Rejected Designer Verification Cannot Be Resubmitted

**Evidence: Firestore emulator reproduced with a successful pending-state control.**

The actual owner update shape, changing status and verificationStatus to pending, was denied for a rejected record. The same change succeeded for an already-pending record.

Sources:

- `apps/fabricator-app/lib/features/auth/data/repositories/architect_verification_repository.dart:94`: submission prepares pending status and merges it into the existing KYC record.
- `firestore.rules:1461`: only unchanged status or not_submitted-to-pending is permitted for owners.
- `apps/office_suite/lib/modules/architects/screens/architects_screen.dart:236`: rejection guidance tells users to correct their details and submit again.

Impact: the recovery journey promised by Office is blocked. The repository uploads a new credential before the denied Firestore write, so attempts can also leave unattached uploads.

Fix: implement an explicit rejected-to-pending resubmission contract with a new revision, cleared authoritative review metadata and idempotent upload association. Coordinate with B01; do not simply allow arbitrary status changes.

Acceptance: reject, correct, resubmit, review again; include upload failure and duplicate retry cases.

### B06 - Designer Profile Completion Fails After Partially Saving Identity

**Evidence: Firestore emulator reproduced using the exact write shapes and a nested-map control.**

The first owner identity write succeeded. The second write with keys such as architectWorkspace.profileName passed to set-with-merge was denied. An equivalent nested architectWorkspace map succeeded.

Source: `apps/fabricator-app/lib/features/auth/data/datasources/professional_access_remote_datasource.dart:109` and line 111.

Impact: Designer setup/identity completion reports failure after name, city and role have already changed. Dotted keys in this set payload are treated as literal fields rather than the allowed nested workspace map.

Fix: use a nested map with merge, or an appropriate update operation using field paths. Prefer one atomic identity operation; retain the root field allow-list.

Acceptance: complete a new Designer profile, add Designer to an existing account, retry after an interrupted completion, and verify nested storage with no dotted top-level fields.

### B07 - An Upload Completion Can Attach The Previous Account's Data To A New Session

**Evidence: source-traced asynchronous race; not device-reproduced.**

`uploadProjectAssets` captures account A for upload, then `saveProjectWithAssets` mutates a singleton workspace after awaiting that upload. No originating UID/session generation is checked at that continuation. If the user switches to account B before completion, `_persist` reads the current user B and can save A's submitted project text and media references under B. Resetting the singleton on auth changes does not cancel outstanding continuations.

Sources in `apps/fabricator-app/lib/features/architect_workspace/data/architect_workspace_store.dart`:

- Line 103: session reset listener.
- Line 317: upload followed by project creation.
- Line 359: upload captures the current user.
- Line 699: persistence resolves the current user again.

Related portfolio/design/photo operations also deserve the same session-ownership review; they were not all dynamically exercised.

Impact: conditional cross-account data contamination on a shared device. The probability depends on upload timing and whether a session switch occurs; this report does not claim a reproduced production disclosure.

Fix: bind every operation and its staged assets to an originating UID and session generation. Check that identity after every network wait and before store/cache mutation. Cancel or quarantine old-session work rather than reassigning it.

Acceptance: delay an upload, sign out A, sign in B, then complete the upload; neither B's state nor its cache/public projection may receive A's operation.

## Medium-Priority Findings

### B04 - Admin Publishing Removes The Design From Its Owner's Library

**Evidence: actual publishing function exercised against Firestore emulator.**

Admin publishing added a gallery product and deleted the source draft. The Designer's authorized library query subsequently returned no record for that design, so publishing does not move it to the Approved tab.

Sources:

- `apps/admin-panel/src/firebase/services.js:3473`: add a gallery document, then delete the draft at line 3476.
- `apps/fabricator-app/lib/features/architect_workspace/presentation/pages/architect_design_library_page.dart:42`: library reads only product_drafts.
- Same file, line 215: Approved view filters those draft records by approved status.

Fix: preserve a stable owner design record with publication status and canonical publishedProductId, or provide a repository that combines owned drafts and published designs without losing identity. Do not create duplicate product identities to populate the tab.

Acceptance: upload as Designer, publish as Admin, return to the Approved tab, open the canonical product and its description. As a related UI gap, rejected status is excluded from both current tabs; preserve a visible rejection/recovery path.

### B05 - Concurrent Publishing Creates Duplicate Products

**Evidence: actual publishing function exercised twice with controlled overlapping reads.**

Both reviewers read the same draft before either completed publishing. Each addDoc generated a separate gallery document; both calls completed. The emulator contained two products for one source design.

Source: `apps/admin-panel/src/firebase/services.js:3384` and line 3473.

Impact: double actions, multiple reviewers or a retry after an uncertain response can create separate gallery identities. The two-step write/delete also permits a published product to coexist with a still-pending draft if deletion fails.

Fix: use a server-authorized transactional publish operation with a stable source identity, deterministic target or operation ID, and expected revision. A retry must return the existing publication.

Acceptance: simultaneous reviewers, double-click, lost response and failure between operations must produce exactly one canonical product.

## Verification And Limits

The new probe is `/tmp/ge-deep-professional-audit-20260903.cjs`. Its final run exited 0 after all six adverse findings were reproduced. It used only local `demo-get-estimates` Firestore and Storage fixtures. It did not access or modify production.

For B04/B05, the probe loaded the actual publishProductDraft function body from the Admin source. Firebase reads/writes ran against emulator rules using an authenticated Admin fixture. Taxonomy/media helper outputs and actor metadata were isolated with deterministic stubs; this is a persistence/concurrency test, not a full Admin browser test. The concurrent-read barrier deliberately simulates overlapping reviewers.

The first probe run stopped at a test-harness object-realm incompatibility before publishing checks. That harness issue was corrected outside the repository, and the complete run was then repeated successfully. It was not an application defect.

The preceding audit's 378 Flutter tests, seven Functions tests, three analyzers and committed security suite passed. Those results are historical for this pass, not newly rerun claims. This pass focused on new adversarial cross-app integration probes missing from that coverage. B07 still needs an instrumented mobile test.

Inspected checkout: `/Volumes/ExternalDisk/Development/Get-Estimates-main-sync-20260902`, HEAD `14d5cc08`, including existing uncommitted changes. The older configured sibling checkout was not treated as the repaired build.

Codebase Memory MCP was unavailable. Inspection used targeted source/call-site tracing; exhaustive index coverage is not claimed. Live deployed rules, production inventory, device behavior and app-store readiness remain unverified.

## Action Order

1. Close KYC evidence mutability and both conversation-history disclosure paths, including earlier A02.
2. Repair Designer identity completion and rejected-KYC resubmission with integration tests.
3. Make publishing atomic/idempotent and preserve owner-to-product identity.
4. Bind asynchronous operations to the initiating account; address earlier workspace overwrite and recovery findings.
5. Complete the remaining initial/re-audit fixes, then run staged rollout and real-device cross-app acceptance.

No application code, Firebase policy, production data, deployment or APK was changed for this audit. Only audit documentation and required changelog entries were added.
