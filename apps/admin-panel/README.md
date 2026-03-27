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
