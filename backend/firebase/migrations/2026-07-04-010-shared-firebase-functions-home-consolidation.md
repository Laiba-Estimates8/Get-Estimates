# 2026-07-04-010 - Shared Firebase Functions Home Consolidation

## Summary

Consolidate shared Firebase deployment ownership so GetEstimates has:

- one repo-root Firebase CLI entry point
- one shared Functions package under `backend/firebase/functions`
- no duplicated app-level Firebase CLI config files for the shared backend

## What moved

Moved the shared Functions package from:

- `E:/Get-Estimates/functions`

to:

- `E:/Get-Estimates/backend/firebase/functions`

Updated the root `firebase.json` Functions source to:

- `backend/firebase/functions`

with codebase:

- `getestimates-backend`

## What was removed

Removed duplicated app-level Firebase CLI config files:

- `apps/homeowner-app/firebase.json`
- `apps/homeowner-app/.firebaserc`
- `apps/fabricator-app/firebase.json`
- `apps/fabricator-app/.firebaserc`
- `apps/office_suite/firebase.json`
- `apps/office_suite/.firebaserc`
- `apps/website/firebase.json`
- `apps/website/.firebaserc`

Removed stale homeowner-only function package copies:

- `apps/homeowner-app/functions`
- `apps/homeowner-app/apps/functions`

## Why

The shared backend already serves:

- homeowner app
- fabricator app
- office suite
- admin panel
- website

Leaving duplicated Firebase CLI configs and duplicate function folders in app directories made it too easy to drift away from the real shared deploy source.

## Verification

- `npm install` in `backend/firebase/functions`
- `npm run build` in `backend/firebase/functions`
- `firebase deploy --only functions:getestimates-backend --project get-estimates-pk`

## Result

The shared backend now deploys from one functions home:

- `backend/firebase/functions`

The repo root remains the only Firebase CLI deployment entry point for:

- `firebase.json`
- `.firebaserc`
- `firestore.rules`
- `firestore.indexes.json`
- `storage.rules`
- `storage.cors.json`
