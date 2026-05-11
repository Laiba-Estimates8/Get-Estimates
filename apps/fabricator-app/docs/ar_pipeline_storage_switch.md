# AR Pipeline Storage Switch Contract

This app writes AR jobs with an explicit storage target so backend workers can route outputs without changing mobile code.

## Firestore Collection

`ar_generation_jobs`

## Required Request Fields (written by app)

- `id`: string
- `user_id`: string
- `style_id`: string
- `width`: number (meters)
- `height`: number (meters)
- `rotation_radians`: number
- `storage_provider`: `firebase` (preferred) — legacy `backblaze` is deprecated and not used in this repo
- `status`: `queued`
- `created_at`: ISO-8601 string
- `updated_at`: ISO-8601 string

## Worker Update Fields (written by backend)

- `status`: `processing` | `completed` | `failed`
- `updated_at`: ISO-8601 string
- `model_url`: optional public or signed HTTPS URL (preferred when available)
- `output_path`: optional object path within the bucket (when using Firebase Storage)
- `error_message`: optional error details

## URL Resolution Rules (app-side)

1. If `model_url` exists, app uses it directly.
2. For **Firebase**, the worker should upload the GLB to **Cloud Storage** and set `model_url` (signed URL or download URL). Firestore holds metadata only — not the binary.
3. Legacy Backblaze concatenation (`BACKBLAZE_CDN_BASE_URL` + `output_path`) is not implemented in-app; use `model_url`.

## Window mesh API (`services/window-mesh-api`)

When `WINDOW_MESH_USE_FIREBASE=true`, the mesh service uploads to Firebase Storage and can record a row in Firestore (`WINDOW_MESH_FIRESTORE_COLLECTION`). Response includes `storage_provider`, `output_path`, and a signed `model_url`.

## Runtime Flags

- `AR_STORAGE_PROVIDER=firebase` (default)
- Optional legacy: `BACKBLAZE_CDN_BASE_URL` — only if you still run a custom worker that serves B2 URLs via `model_url`
