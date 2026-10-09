# Layout planning contract (2026-10-09; rules deployed)

Homeowner entry: Architecture > Plan your layout. After submission, a trusted
Cloud Function creates a rule-based starter concept PDF and publishes it to the
request. This is a preliminary concept, not a construction-ready architectural plan.

`layout_plan_requests/{id}` holds ownerUid, immutable brief and reference paths,
status, createdAt/updatedAt, latestVersionId, responseNote and respondedVersionId.
The backend may add `autoGeneration` state written only by Admin SDK. New requests
move from `submitted` through `in_design` to `delivered` when the PDF version is
ready. The stable version ID is `rule-based-concept-v1`; retries reuse the same
version and storage path and never replace an existing delivered version.
Brief fields and bounds are enforced in root Firestore rules. Width/depth use the
explicit ft/m unit, never an inferred marla conversion. Query ownerUid only and
sort locally: no new composite index. Drafts remain on-device until submission.

States: submitted, needs_information, in_design, under_review, delivered,
revision_requested, completed. Staff may include a `staffNote` explaining progress
or clarification. A revision or acceptance transaction also creates an immutable
`responses/{versionId}` record with status, note and server createdAt. One response
per delivered version. The app only responds to the current delivered version.

The owner-authenticated, App Check protected callable supports recovery for a
previously submitted request. A Firestore create trigger also generates concepts
for new submissions if the app closes after submit. Both paths are idempotent and
use the same deterministic renderer; generation failures leave the request
retryable. No AI service or external model key is used.

Each PDF has one page per requested floor with schematic room zones derived from
the requested dimensions and room counts. The document clearly says it is a
preliminary concept and requires professional verification for dimensions,
structure, ventilation, setbacks and local approvals. Reference photos are kept
private but are not interpreted by this rule-based generator.

Reference photos: up to five JPEG/PNG images, 10 MiB each, private immutable objects
at `layout_plans/{uid}/{id}/references/{uniqueName}`. Users can remove a selection
before submission; unattached uploads require future staff retention cleanup.
Delivery PDFs: 20 MiB max. No public download-token URLs are stored or displayed.
Security is owner-or-existing-admin/support; other homeowners/guests cannot read.

Draft writes are serialized and namespaced by UID (guest separately); drafts are
claimed after the explicit sign-in-to-submit flow. A stable ID makes retry after
uncertain submission safe; existing records are checked before creating another.
Submission/response transactions require connectivity, and errors preserve drafts.
Existing Firestore disk cache supports last-known request viewing; stale/pending
data is labeled. No notification infrastructure, paid ordering, regulatory
approval or new admin dashboard is included. The generator is deterministic,
not AI-assisted or construction-approved.

Deployment: root Firestore + Storage rules were tested and deployed on 2026-10-09
before shipping the mobile feature. The generator uses the existing private
delivery path and Admin SDK; no rule broadening or new index is required. Root
firebase.json must continue to include the shared Functions codebase. Existing
apps do not use these new paths. Functions deployment and physical-device
validation remain rollout acceptance checks.
