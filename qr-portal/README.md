# qr-portal

User-facing QR portal page (outside of `apps/website` and admin panel).

Files:

- `index.html` — standalone, responsive QR portal page that checks Firestore collection `qr_portal` and renders Login and Signup cards.
- `assets/` — QR image assets used by the page.

Notes:

- This page is separate from the admin app.
- The tracked links are:
  - `https://get-estimates-website.web.app/qr/login`
  - `https://get-estimates-website.web.app/qr/signup`
- Those routes are handled by Firebase Functions and now store QR portal events in Firestore collection `qr`.
- The portal page reads Firestore collection `qr_portal` publicly.
- Recommended docs in `qr_portal`:
  - `login`
  - `signup`
- Recommended fields per doc:
  - `key`
  - `badge`
  - `title`
  - `description`
  - `actionUrl`
  - `qrImage`
  - `notes`
  - `enabled`
- If Firestore is empty or unavailable, the page falls back to local Login and Signup QR assets.
