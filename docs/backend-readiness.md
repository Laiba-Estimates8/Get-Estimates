# Backend Readiness Guide

This repository is prepped so backend work can start without blocking frontend setup.

## Already Prepared

- Firebase project aligned: `get-estimates-pk` (Android + iOS Flutter app).
- Firestore rules and indexes added:
  - `firestore.rules`
  - `firestore.indexes.json`
- Storage rules added:
  - `storage.rules`
- Firebase Hosting targets configured:
  - `website` -> `web-app/dist`
  - `admin` -> `admin-panel/dist`
- React apps scaffolded and Firebase wired:
  - `web-app/`
  - `admin-panel/`

## Collection Plan (Current)

- `users` (with `role` for admin/support checks)
- `inspiration_gallery`
- `bids`
- `support_threads`
- `support_threads/{threadId}/messages`

## One-Time Firebase Console Setup

These items require your Firebase console account and cannot be completed from local code alone.

1. Enable Authentication providers (at least Email/Password).
2. Create two Firebase Web Apps (one for `web-app`, one for `admin-panel`) or reuse one.
3. Copy web SDK config values into:
   - `web-app/.env`
   - `admin-panel/.env`
4. Add custom claims for elevated users:
   - `role: "admin"` or `role: "support"` in Auth token claims.
5. Verify Firestore and Storage are in production mode with deployed rules.

## Local Startup

```bash
cd web-app
npm install
npm run dev
```

```bash
cd admin-panel
npm install
npm run dev
```

## Deploy Commands

```bash
npm --prefix web-app run build
npm --prefix admin-panel run build
firebase target:apply hosting website get-estimates-website
firebase target:apply hosting admin get-estimates-admin
firebase deploy --only hosting,firestore:rules,firestore:indexes,storage
```
