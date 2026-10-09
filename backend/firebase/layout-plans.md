# Layout planning contract (2026-10-09; rules deployed)

Homeowner entry: Architecture > Plan your layout. This is a staff-prepared concept
service, not automated architectural generation. No payment or turnaround promise.

`layout_plan_requests/{id}` holds ownerUid, immutable brief and reference paths,
status, createdAt/updatedAt, latestVersionId, responseNote and respondedVersionId.
Brief fields and bounds are enforced in root Firestore rules. Width/depth use the
explicit ft/m unit, never an inferred marla conversion. Query ownerUid only and
sort locally: no new composite index. Drafts remain on-device until submission.

States: submitted, needs_information, in_design, under_review, delivered,
revision_requested, completed. Staff may include a `staffNote` explaining progress
or clarification. A revision or acceptance transaction also creates an immutable
`responses/{versionId}` record with status, note and server createdAt. One response
per delivered version. The app only responds to the current delivered version.

Staff delivery procedure (admin/support; dedicated admin UI is not included):
1. Upload a PDF to `layout_plans/{ownerUid}/{id}/deliveries/{uniqueName}.pdf`.
2. Atomically create `versions/{uniqueVersionId}` with title, notes, pdfPath,
   server createdAt and update the parent latestVersionId/status=delivered,
   updatedAt. Never overwrite a delivery. Use a new version for revisions.
3. The Homeowner app listens to the request and versions and opens/downloads the
   authenticated PDF. It never invents sample delivery data or an ETA.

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
data is labeled. No notification infrastructure, AI generator, paid ordering,
regulatory approval or new admin dashboard is implied by this first app slice.

Deployment: root Firestore + Storage rules were tested and deployed on 2026-10-09 before shipping
the mobile feature. Root firebase.json, indexes and CORS need no change. Existing
apps do not use these new paths. Staff delivery and physical-device validation
remain rollout acceptance checks.
