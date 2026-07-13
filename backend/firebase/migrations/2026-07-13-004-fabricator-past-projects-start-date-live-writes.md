# 2026-07-13 - Fabricator Past Projects Start Date And Live Writes

## Summary

This migration extends the Fabricator profile `past_projects` contract with `startedOn` and connects the Fabricator app add/edit flow to the live Firestore and Storage paths.

## Firestore Changes

Updated path:

- `fabricators/{fabricatorId}/past_projects/{projectId}`

Allowed document key added:

- `startedOn`

The app stores both date fields as normalized `yyyy-MM-dd` strings:

- `startedOn`
- `completedOn`

## Storage Behavior

The Fabricator app uploads selected local images before saving the project document.

Storage path:

- `fabricators/past_projects/{uid}/{projectId}/{fileName}`

Saved image fields:

- `coverImagePath`: first uploaded or retained image URL
- `imagePaths`: ordered uploaded or retained image URLs
- `imageCount`: count of retained images

## Compatibility Notes

- No new composite index is required because the app reads a single fabricator's `past_projects` ordered by `displayOrder`.
- Existing documents without `startedOn` remain valid and render with only the completion date.

## Affected Apps

- `apps/fabricator-app`
