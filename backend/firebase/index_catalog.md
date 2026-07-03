# Index Catalog

This document translates the root [firestore.indexes.json](/E:/Get-Estimates/firestore.indexes.json) into human-readable intent.

## Index Baseline

- source file: `E:/Get-Estimates/firestore.indexes.json`
- documented version: `2026.07.03.1`

## Active Composite Indexes

| Collection Group | Fields | Query Intent | Primary App Consumers |
| --- | --- | --- | --- |
| `bids` | `customerId asc`, `status asc`, `createdAt desc` | homeowner customer bid history filtered by status and recency | homeowner-app, admin-panel |
| `bids` | `vendorId asc`, `status asc`, `createdAt desc` | vendor-oriented bid review by status and recency | fabricator-app legacy surfaces, admin-panel |
| `support_threads` | `participants array-contains`, `updatedAt desc` | inbox/support thread list for a participant ordered by activity | homeowner-app, fabricator-app, admin-panel, website |
| `inspiration_gallery` | `category asc`, `createdAt desc` | category-filtered gallery listing ordered by newest | homeowner-app, fabricator-app, admin-panel, website |
| `inspiration_gallery` | `status asc`, `updatedAt desc` | admin moderation or filtered gallery status views | admin-panel, catalog ops |
| `responses` | `vendorId asc`, `createdAt desc` | fabricator submitted responses ordered by recency | fabricator-app, admin-panel |
| `saved_estimates` | `userId asc`, `updatedAt desc` | user estimate list ordered by latest update | homeowner-app, fabricator-app |
| `bid_projects` | `homeownerId asc`, `createdAt desc` | homeowner project list ordered by creation time | homeowner-app, admin-panel |
| `bid_projects` | `homeownerId asc`, `designId asc` | homeowner project lookup filtered by design | homeowner-app |
| `notifications` | `targetUserId asc`, `isRead asc` | unread/read notification filtering per user | homeowner-app, fabricator-app, office_suite |
| `attendance` | `userId asc`, `checkIn asc` | employee attendance lookup by user and check-in time | office_suite |
| `salary_logs` | `month asc`, `userId asc` | monthly salary lookup per user | office_suite |
| `chat_threads` | `participants array-contains`, `threadKey asc` | office chat thread lookup by participant and stable thread key | office_suite |

## Rules For Future Index Changes

- add an index only for a real query shape
- record the owning feature and app consumers
- if a query can be simplified instead of broadening indexes, prefer the code fix
- update root `firestore.indexes.json` first
- sync app mirrors in the same slice
- add or update the schema changelog and migration record

## Mirror Note

Current app mirrors of the root index file:

- `apps/homeowner-app/firestore.indexes.json`
- `apps/fabricator-app/firestore.indexes.json`
- `apps/office_suite/firestore.indexes.json`
