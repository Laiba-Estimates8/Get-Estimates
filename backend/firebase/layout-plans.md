# Layout planning contract (2026-10-09; rules deployed)

Homeowner entry: Architecture > Plan your layout. After submission, a trusted
Cloud Function creates a rule-based starter concept PDF and publishes it to the
request. This is a preliminary concept, not a construction-ready architectural plan.

`layout_plan_requests/{id}` holds ownerUid, immutable brief and reference paths,
status, createdAt/updatedAt, latestVersionId, responseNote and respondedVersionId.
The backend may add `autoGeneration` state written only by Admin SDK. New requests
move from `submitted` through `in_design` to `delivered` when the PDF version is
ready. The deployed landscape renderer uses version ID `rule-based-concept-v7`; retries reuse the same
version and storage path and never replace an existing delivered version.
Version 2 corrects PDF page/content object references and wraps room labels to
keep them inside narrower schematic cells. Version 3 adds individual rooms,
a connected central hall, aligned stair footprints, thick partition/exterior
walls, door openings and swing arcs, external windows, indicative furniture,
approximate room areas, metric or feet/inch dimensions and a road-relative north
arrow when orientation is known. That historical v3 output placed road/front at
the bottom. The current v7 drawing is rotated clockwise onto a landscape sheet,
with its front at the left and an accordingly rotated compass. It uses bounded
templates rather than weighted room compression or a universal architectural
solver. Unsupported briefs go to `under_review` with `needs_review` generation
state and no fabricated delivery. Existing delivered versions and their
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
use the same deterministic renderer. Transient service failures remain retryable;
permanent template constraints require planning review without endless event
retries. No AI service or external model key is used.

Each PDF has one page per requested floor with dimensioned concept rooms derived from
the requested dimensions and individual room counts. Occupied spaces have
connected access; the four-bedroom single-floor template has two attached baths
and a common bath. Stairs are included only in the relevant multi-floor template
and align across those floors. Nominal room areas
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
real submission and physical-device PDF viewing remained acceptance checks for
that release. The authorized v7 publication on 2026-10-19 is recorded below.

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

## Version 5: single-storey four-bedroom correction (2026-10-19, local candidate)

The latest inspected delivered request is 35 x 70 ft, one floor, four bedrooms,
three bathrooms, one kitchen and one parking bay, facing south. Its delivered v3
PDF places a staircase in a single-storey brief and uses a full-length corridor.
Those existing deliveries remain immutable and are not replaced by this change.

The current local renderer is `rule-based-concept-v5`. It preserves the v4
two-bedroom-per-floor program and adds a separate single-storey four-bedroom
program for plots 35-38 ft wide and 70-85 ft deep, up to three bathrooms, one
kitchen and one parking bay. Metric equivalents use the same geometry.

For the 35 x 70 ft case, the front contains an 11 x 16 ft nominal car porch,
separate pedestrian porch/lobby and drawing room. A family living/dining zone
connects to the kitchen and a 4 ft clear private passage. Four nominal
12.25 x 14 ft bedrooms flank that passage; two baths are attached to the left
bedrooms, and the third is accessed from the passage. A service court has side
access. No staircase is inserted into the single-floor program. Bedrooms and
the kitchen face proposed open strips, the common bath faces the utility court,
and the internal attached bath has a proposed rooflight/exhaust provision.

Proposed 3 ft side strips and 4 ft minimum rear open space are planning
assumptions, not verified local setbacks. Room clear dimensions allow an
indicative six-inch partition; floor areas and furniture remain conceptual.
The v5 PDF dimensions are derived from the actual rear partition positions,
instead of labeling the full inner width as two equal halves when a passage
divides the bedrooms. The internal bath ventilation provision requires detailed
design. This is a bounded concept generator, not an architectural solver.

Local preview: `output/pdf/layout-correction-2026-10-19/corrected-35x70-four-bedroom-plan.pdf`.
No deployment or live request/version mutation is part of preparing this preview.
Publishing a future version does not refresh already delivered PDFs; a revision
must be issued as a new version through the existing private delivery contract.

## Version 6: supplied architectural reference style (2026-10-19, local candidate)

The owner supplied a floor-plan reference with grey wall poche, thin fixture and
furniture outlines, room-area labels and stacked exterior dimension chains.
The local `rule-based-concept-v6` renderer adopts those drawing conventions
while retaining the saved plot dimensions, orientation and room program.

Wall bands are united geometrically before outlining, and door/window openings
are cut from the union. Shared partitions are drawn once at their nominal
thickness, with wall returns at jambs. Fine window lines, paired bed pillows,
curved dining-chair symbols and smaller room labels establish the line hierarchy.
The compact sheet header allocates more page space to the plan. Front/rear
partition chains and left/right room and opening-jamb chains are derived from
actual coordinates; overall plot dimensions remain separate. Segments shorter
than 1.25 ft retain their station marks without a crowded dimension label.

The new drawing helper is pure geometry; it changes no saved request fields,
security rules, indexes or storage contract. Existing template limits and
conceptual side-strip/ventilation assumptions still apply. Single-floor and
two-floor output are locally rendered and checked. Publication remains pending.

Preview: `output/pdf/layout-reference-2026-10-19/architectural-35x70-four-bedroom-plan.pdf`.

## Version 7: landscape presentation (2026-10-19, deployed)

At the owner's explicit request, the drawing is rotated 90 degrees clockwise
onto an A4 landscape sheet (842 x 595 PDF points). The saved front remains
35 ft and depth remains 70 ft; room geometry and road direction do not change.
The 70 ft depth appears horizontally, with the 35 ft front/road edge on the left.
Furniture, openings, exterior dimensions and the compass direction rotate with
the drawing. Room labels, header and footer are typeset upright in sheet space;
the PDF page itself does not use a Rotate flag. Nominal room dimensions retain
their original width/depth meanings. Live version is rule-based-concept-v7.

Preview: `output/pdf/layout-landscape-2026-10-19/landscape-35x70-four-bedroom-plan.pdf`.
Both exact functions were deployed from an isolated release containing only the
layout exports and dependencies. Live metadata confirms ACTIVE revisions
`autogeneratehomeownerlayoutonsubmit-00004-yuj` and
`generatehomeownerlayoutconcept-00004-hun`. Downloaded deployed source matched all
ten inspected TS/JS files for each function. Trigger retry policy and callable
App Check enforcement remain unchanged. No other functions or shared rules were
deployed.

With explicit authorization, request `vK3W32Tt3ruLWT4w8Jqb` received a new private
`rule-based-concept-v7` version titled **Corrected landscape layout**. Parent state
is Delivered and latestVersionId is v7. The saved owner/brief, old v3 version and
old PDF were verified unchanged. Publication used create-only version/object
writes and a conditional request update. New response fields were reset for the
new delivery; prior response/version history was not deleted.

The downloaded live PDF is byte-identical to the approved preview: 69,843 bytes,
SHA-256 `0948f7143f09bae9de238a53bc0b3e7e007002fc780332de11d5dd0579a65fee`.
Strict PDF parsing and rendered inspection confirm landscape orientation and the
35 ft front / 70 ft depth. The app watches versions and marks latestVersionId as
Latest concept, so no mobile binary update is required for this delivery.
No phone was connected for an independent native screen check.

Release evidence: `output/layout-publish-2026-10-19/`. Before-deployment source
archives and request/version hashes are retained there. Historical v4-v6 sections
above describe intermediate candidates; their accepted behavior is now included
in the deployed v7 release. Other existing requests were not changed.
