# Admin Panel (React + Vite)

Admin-side web app for moderation/support workflows in `get-estimates-pk`.

## Setup

1. Copy `.env.example` to `.env`.
2. Fill Firebase web SDK values.
3. Start app:

```bash
npm install
npm run dev
```

## Included Pages

- `/login` - Firebase email/password admin sign-in.
- `/` - dashboard metrics.
- `/bids` - latest bids list.
- `/support` - support threads list with status updates.
- `/gallery` - upload to `inspiration_gallery`.

## Build

```bash
npm run build
```

Output goes to `dist`, which is mapped to Firebase Hosting target `admin` from repo root `firebase.json`.

## Firebase Helpers

- `src/firebase/config.js` - app/auth/firestore/storage bootstrap.
- `src/firebase/auth.js` - sign-in/sign-out + auth watcher helpers.
- `src/firebase/services.js` - gallery upload, bids fetch, support threads fetch/update.

## Shared Firebase Backend

This app uses the shared GetEstimates Firebase backend.

- Shared schema, security model, index catalog, compatibility tracking, and backend migration rules are documented at:
  - `E:\Get-Estimates\backend\firebase\README.md`
  - `E:\Get-Estimates\backend\firebase\apps\admin-panel.md`
- App-local Firebase web bootstrap and environment setup stay in this app.
- Shared collections, schema, rules, indexes, storage policy, and cross-app backend contracts are governed from the repo root first.
- Shared Firestore rules, shared Firestore indexes, and shared Storage rules are managed only at the repo root.
- If backend contract changes are needed from this app, go back to the repo root and edit the authoritative shared file there first:
  - `E:\Get-Estimates\firebase.json`
  - `E:\Get-Estimates\.firebaserc`
  - `E:\Get-Estimates\firestore.rules`
  - `E:\Get-Estimates\firestore.indexes.json`
  - `E:\Get-Estimates\storage.rules`
  - `E:\Get-Estimates\storage.cors.json`
- Keep the change scoped to the shared contract your slice actually needs and do not mix in unrelated rule behavior for other apps.
