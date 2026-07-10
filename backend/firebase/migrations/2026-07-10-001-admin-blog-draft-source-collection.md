# 2026-07-10 - Admin Blog Draft Source Collection

## Summary

The shared Firebase contract now documents `blogsdrafts` as an admin-only source collection for imported website blog drafts.

## User Impact

- Admins can see imported Firebase blog drafts in the admin Blog Manager.
- Website visitors still only read published `blog_posts`; `blogsdrafts` remains private.

## Backend Contract

- Added root Firestore rule coverage for `blogsdrafts/{draftId}`.
- Allowed reads only for recognized admin-panel publisher profiles.
- Blocked client create, update, and delete writes on `blogsdrafts`.

## Apps Affected

- `apps/admin-panel`

## Verification

- Admin panel build should pass after the app-side fetch update.
- Firestore rule deployment is required before production admin clients can read `blogsdrafts`.
