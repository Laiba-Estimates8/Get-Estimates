# 2026-07-13 - Fabricator Profile Past Projects Proposed Contract

## Status

- `proposal_only`: this document defines the intended shared backend contract before live Firestore rules, indexes, and Storage paths are activated
- no root Firebase rules, indexes, or storage policy are changed by this proposal alone

## Goal

Replace the Fabricator profile `Recent Product` placeholder area with a real `Past Projects` experience that supports:

- profile-facing ordered project cards
- multiple project images
- full project details
- edit and update flows
- drag-and-drop project ordering for profile display

## Proposed Firestore Path

`fabricators/{fabricatorId}/past_projects/{projectId}`

Why this path:

- keeps ownership clearly scoped to the signed-in fabricator
- stays close to the existing `fabricators/{fabricatorId}` profile contract
- avoids mixing showcase/profile projects with bid-project marketplace records

## Proposed Document Shape

```json
{
  "id": "pp_20260713_gate_lahore_01",
  "ownerUid": "fabricator-auth-uid",
  "title": "Modern Main Gate Installation",
  "summary": "Powder-coated steel gate with side pedestrian panel.",
  "description": "Installed a custom matte-black main gate for a double-story home with integrated pedestrian access and concealed hinges.",
  "locationLabel": "DHA Phase 6, Lahore",
  "startedOn": "2026-06-05",
  "completedOn": "2026-06-21",
  "priceLabel": "PKR 485,000",
  "displayOrder": 0,
  "tags": ["main_gate", "steel", "powder_coated"],
  "coverImagePath": "fabricators/past_projects/{uid}/{projectId}/cover.jpg",
  "imagePaths": [
    "fabricators/past_projects/{uid}/{projectId}/cover.jpg",
    "fabricators/past_projects/{uid}/{projectId}/detail_01.jpg",
    "fabricators/past_projects/{uid}/{projectId}/detail_02.jpg"
  ],
  "imageCount": 3,
  "isPublishedOnProfile": true,
  "createdAt": "<server timestamp>",
  "updatedAt": "<server timestamp>"
}
```

## Field Notes

- `ownerUid`: must match the parent fabricator identity for easier collection-group safety checks if ever needed later
- `title`: short project headline shown on cards and detail pages
- `summary`: one-line profile card summary
- `description`: full detail-page narrative
- `locationLabel`: human-readable city/area label for profile display only
- `startedOn`: ISO date string for the project start date
- `completedOn`: ISO date string for stable sorting and formatting
- `priceLabel`: display-first price field because many jobs are negotiated or approximate
- `displayOrder`: explicit profile ordering controlled by the fabricator
- `tags`: backend-safe slugs; UI should normalize for display
- `coverImagePath`: primary image path used on profile tiles
- `imagePaths`: ordered gallery paths for detail and edit flows
- `imageCount`: cheap summary field for profile cards and admin lists
- `isPublishedOnProfile`: allows draft/private projects later without a schema redesign

## Proposed Storage Path

`fabricators/past_projects/{fabricatorId}/{projectId}/{fileName}`

Recommended conventions:

- first uploaded image can be promoted to `cover.jpg`
- remaining images can use deterministic names such as `detail_01.jpg`
- file metadata should include:
  - `ownerUid`
  - `projectId`
  - `feature: "past_projects"`

## Ordering Contract

- profile display order is driven by ascending `displayOrder`
- reorder writes should rewrite the visible project list in one batch/transaction when the live backend is added
- edit-page image order is driven by the order inside `imagePaths`

## Read And Write Intent

When this contract goes live, intended access should be:

- fabricator owner:
  - read own past projects
  - create own past projects
  - update own past projects
  - reorder own past projects
  - upload and replace own project images
- admin/office oversight:
  - optional read access if moderation/support needs it
- homeowner/public:
  - no direct raw collection access by default
  - future homeowner/public profile exposure should be mediated by explicit read rules or a projected public-safe view

## Index Expectations

Likely first index need once live queries are added:

- collection: `past_projects` as collection group or parent query
- fields:
  - `isPublishedOnProfile`
  - `displayOrder`

If the app reads only `fabricators/{uid}/past_projects` ordered by `displayOrder`, no composite index should be needed initially.

## Migration And Compatibility Notes

- this contract should not replace `fabricators/{fabricatorId}/projects/{projectId}` automatically because that older path may contain internal workflow data not meant for profile showcase use
- if a future migration reuses internal project records, only explicitly curated/published items should be copied into `past_projects`
- image/file storage should remain independent from bid-project attachments and verification uploads

## App Flow This Contract Supports

1. `My Profile` shows top ordered past projects with cover image cards
2. `View All` opens the full ordered past-project list
3. `View` opens a project details page with gallery
4. `Edit` opens the project editor
5. reorder in the past-project list updates `displayOrder`
6. reorder inside the editor updates `imagePaths`

## Current Implementation Scope

The current Fabricator app implementation may ship with:

- local seeded/session-backed past-project data
- TODO markers where Firebase reads, writes, and Storage uploads should be connected later

That is acceptable as long as the app uses the field names and ordering model defined in this document so the later backend cutover stays small.
