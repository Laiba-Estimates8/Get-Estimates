# Layout planning contract (2026-10-09; rules deployed)

Homeowner entry: Architecture > Plan your layout. After submission, a trusted
Cloud Function creates a rule-based starter concept PDF and publishes it to the
request. This is a preliminary concept, not a construction-ready architectural plan.

`layout_plan_requests/{id}` holds ownerUid, immutable brief and reference paths,
status, createdAt/updatedAt, latestVersionId, responseNote and respondedVersionId.
The backend may add `autoGeneration` state written only by Admin SDK. New requests
move from `submitted` through `in_design` to `delivered` when the PDF version is
ready. The deployed reference-style renderer uses version ID `rule-based-concept-v3`; retries reuse the same
version and storage path and never replace an existing delivered version.
Version 2 corrects PDF page/content object references and wraps room labels to
keep them inside narrower schematic cells. Version 3 adds individual rooms,
a connected central hall, aligned stair footprints, thick partition/exterior
walls, door openings and swing arcs, external windows, indicative furniture,
approximate room areas, metric or feet/inch dimensions and a road-relative north
arrow when orientation is known. Road/front remains at the bottom of the sheet;
the compass changes with the saved road direction. Rooms are distributed by
weighted area, not an architectural optimization or building-code solver.
Compact room/parking allowances are explicitly flagged; they are not silently
presented as verified usable spaces. Existing delivered versions and their
immutable PDF objects are not replaced. Pending requests created before trigger deployment need explicit
owner retry or a bounded operator recovery; create triggers do not replay old
documents. Recovery must preserve the saved owner and brief and use conditional,
idempotent writes to the existing private delivery path.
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

Each PDF has one page per requested floor with dimensioned concept rooms derived from
the requested dimensions and individual room counts. Each room opens into the
hall or entry, the stair footprint aligns across floors, and nominal room areas
allow an indicative six-inch partition thickness. Dimensions remain approximate;
page-fit printing is not a fixed architectural scale. The document clearly says it is a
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
apps do not use these new paths. Both layout functions were updated to the
corrected version-2 renderer on 2026-10-13. With explicit approval, the two
existing pending requests were recovered using inspected PDFs and conditional
writes. Later that day, both functions were updated to the reference-style
version-3 renderer for new requests. Live source archives were verified against
the inspected release; existing version-2 deliveries remain unchanged. A future
real submission and physical-device PDF viewing remain acceptance checks.

## Version 4 space-planning candidate (not deployed)

The local renderer now prepares `rule-based-concept-v4` for review. The confirmed
brief is 35 x 70 ft, two floors, four bedrooms, three bathrooms and one kitchen.
It uses two bedrooms per floor, two bathrooms downstairs and one upstairs;
the upper floor has a study instead of another kitchen.

The proposal replaces the long central corridor with shared living/dining zones,
a short transverse private hall and bedroom/dressing groups. Bathroom footprints
are 6 x 8 ft, stair footprints 7 x 16 ft, and bedrooms approximately 14 x 13.5 ft
clear in the confirmed brief. Furniture uses physical footprints and openings
have explicit access edges and swing-clearance rectangles. Proposed 3 ft side
open strips and the rear open area are draft assumptions requiring site/bylaw
verification; they are not verified regulatory setbacks.

The entrance revision separates the pedestrian gate from the vehicle gate.
A four-foot pedestrian approach leads through the porch and a four-foot main
door into an 8 x 8 ft nominal lobby, with a clear opening into the living area.
Gate/door labels and directional arrows make the street-to-living route visible.
The stair landing remains accessible from the lobby without obstructing that
route. The upper floor has a corresponding landing and balcony.

This is a bounded template, not a universal architectural solver. It currently
accepts plot widths 35-38 ft and depths 70-85 ft (including metric equivalents),
two bedrooms per floor, at most two bathrooms and one kitchen per floor, and at
most one parking bay. Other briefs require manual space planning; the candidate
does not shrink rooms/furniture to manufacture a drawing.

In the candidate backend, unsupported geometry sets the existing request state
to `under_review`, with backend-owned `autoGeneration.status=needs_review`,
`reason=template_constraints` and the version ID. No PDF/version is delivered.
The owner callable returns `failed-precondition`; the create trigger acknowledges
permanent planning failures instead of retrying forever. Temporary storage or
service failures remain retryable. Existing delivered PDFs are preserved.

The candidate has only been locally built and tested with dependency-controlled
function handlers and PDF/geometry checks. Neither this renderer nor its review
state behavior has been deployed. Review both floor pages before publication.
