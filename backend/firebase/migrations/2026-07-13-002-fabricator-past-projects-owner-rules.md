# 2026-07-13 - Fabricator Past Projects Owner Rules

## Summary

This migration activates the shared backend contract for Fabricator profile `past_projects` by adding owner-managed Firestore access and owner-managed Storage uploads for project images.

## Firestore Changes

Activated path:

- `fabricators/{fabricatorId}/past_projects/{projectId}`

Owner permissions:

- signed-in fabricator can `get`, `list`, `create`, `update`, and `delete` only under their own `fabricators/{uid}` path

Elevated permissions retained:

- admin/support
- office oversight roles already used for fabricator operations: `operationsmanager`, `admin`, `qc`

Allowed document keys:

- `id`
- `ownerUid`
- `title`
- `summary`
- `description`
- `locationLabel`
- `startedOn`
- `completedOn`
- `priceLabel`
- `displayOrder`
- `tags`
- `coverImagePath`
- `imagePaths`
- `imageCount`
- `isPublishedOnProfile`
- `createdAt`
- `updatedAt`

## Storage Changes

Activated path:

- `fabricators/past_projects/{uid}/{projectId}/{fileName}`

Owner permissions:

- signed-in fabricator owner can upload, replace, read, and delete their own past-project images

Upload guards:

- content type must match `image/*`
- max file size `10 MB`

Elevated permissions retained:

- signed-in managers through the existing `canManageFabricatorStorage()` rule path

## Compatibility Notes

- this path is intentionally separate from `fabricators/{fabricatorId}/projects/{projectId}` so showcase content can evolve independently from older internal project records
- no new Firestore composite index is required for the initial expected query shape of reading one fabricator's `past_projects` ordered by `displayOrder`

## Affected Apps

- `apps/fabricator-app`
- admin/support and office oversight tooling can also read/manage the path through elevated shared rules
