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
