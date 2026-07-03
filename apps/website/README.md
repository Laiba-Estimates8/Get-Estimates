# Web App (React + Vite)

Customer-facing website scaffold for `get-estimates-pk`.

## Setup

1. Copy `.env.example` to `.env`.
2. Fill Firebase web SDK values.
3. Run:

```bash
npm install
npm run dev
```

## Build

```bash
npm run build
```

Output goes to `dist`, which is mapped to Firebase Hosting target `website` from repo root `firebase.json`.

## Firebase Helpers Included

- `src/firebase/config.js` - app/auth/firestore/storage bootstrap.
- `src/firebase/auth.js` - website sign-in/sign-up/sign-out + auth listener.
- `src/firebase/services.js` - starter APIs for:
  - reading `inspiration_gallery`
  - creating `support_threads`

## Shared Firebase Backend

This app uses the shared GetEstimates Firebase backend.

- App-local Firebase web bootstrap and environment setup stay in this app.
- Shared collections, rules, indexes, storage policy, and cross-app backend contracts are managed from the repo root so website changes stay aligned with homeowner, fabricator, admin-panel, and office-suite consumers.
- Review the root shared Firebase files before changing backend-facing behavior:
  - `E:\Get-Estimates\firebase.json`
  - `E:\Get-Estimates\.firebaserc`
  - `E:\Get-Estimates\firestore.rules`
  - `E:\Get-Estimates\firestore.indexes.json`
  - `E:\Get-Estimates\storage.rules`
  - `E:\Get-Estimates\storage.cors.json`
