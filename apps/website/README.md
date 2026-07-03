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

- Shared schema, security model, index catalog, compatibility tracking, and backend migration rules are documented at:
  - `E:\Get-Estimates\backend\firebase\README.md`
  - `E:\Get-Estimates\backend\firebase\apps\website.md`
- Current shared backend baseline:
  - `schema_version`: `2026.07.03.3`
  - `firestore_rules_version`: `2026.07.03.3`
  - `firestore_indexes_version`: `2026.07.03.1`
  - `storage_policy_version`: `2026.07.03.1`
- App-local Firebase web bootstrap and environment setup stay in this app.
- `apps/website/firebase.json` and `apps/website/.firebaserc` are website-local deployment/bootstrap files only.
- Shared collections, schema, rules, indexes, storage policy, and cross-app backend contracts are governed from the repo root first.
- Shared Firestore rules, shared Firestore indexes, and shared Storage rules are managed only at the repo root.
- Root shared rule changes can still affect this app immediately because it reads and writes the same backend contract.
- If backend contract changes are needed from this app, go back to the repo root and edit the authoritative shared file there first:
  - `E:\Get-Estimates\firebase.json`
  - `E:\Get-Estimates\.firebaserc`
  - `E:\Get-Estimates\firestore.rules`
  - `E:\Get-Estimates\firestore.indexes.json`
  - `E:\Get-Estimates\storage.rules`
  - `E:\Get-Estimates\storage.cors.json`
- Keep the change scoped to the shared contract your slice actually needs and do not mix in unrelated rule behavior for other apps.
