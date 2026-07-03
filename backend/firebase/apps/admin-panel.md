# Admin Panel Firebase Migration Rules

## App Role

`apps/admin-panel` is an elevated operator app for moderation, support, catalog, social planning, and shared backend oversight.

## Main Shared Collections Read

- `users`
- `app_config`
- `categories`
- `products`
- `inspiration_gallery`
- `bid_projects`
- `responses`
- `support_threads/messages`
- `fabricators`
- `fabricators_verification`
- social planner and social reporting collections
- selected office-support and bug-report collections

## Main Shared Collections Write

- `app_config`
- `categories`
- `products`
- `inspiration_gallery`
- social planner collections
- support-management and operational fields on shared collections where rules allow elevated roles

## Mirror Files

- none currently

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- web Firebase bootstrap and environment files
- admin-only UI, services, and tooling code
- app-local hosting/app build setup that does not change shared backend behavior

## Files This App Must Never Treat As Local Authority

- shared collection semantics
- root Firestore rules
- root Firestore indexes
- root Storage rules

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Update the matching backend docs in `backend/firebase/`.
4. No app mirror sync is needed unless mirrors are added later.
5. Update `changelogs/adminpanel/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not treat elevated access as permission to invent undocumented backend fields
- do not remove indexes that support homeowner, fabricator, or office query paths
- do not add admin-only shortcuts that bypass documented role ownership
