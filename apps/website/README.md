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
- Shared collections, schema, rules, indexes, storage policy, and cross-app backend contracts are defined only at the repo root.
- Do not define app-level schema truth, app-level rules truth, or app-level index truth here.
- If backend contract changes are needed from this app, go back to the repo root and edit the shared source of truth there:
  - `E:\Get-Estimates\firebase.json`
  - `E:\Get-Estimates\.firebaserc`
  - `E:\Get-Estimates\firestore.rules`
  - `E:\Get-Estimates\firestore.indexes.json`
  - `E:\Get-Estimates\storage.rules`
  - `E:\Get-Estimates\storage.cors.json`
- Keep the change scoped to the shared contract your slice actually needs and do not mix in unrelated rule behavior for other apps.
