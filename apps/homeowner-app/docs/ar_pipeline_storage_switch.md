# AR Pipeline Storage Switch Contract

This app now writes AR jobs with an explicit storage target so backend workers can route outputs without changing mobile code.

## Firestore Collection

`ar_generation_jobs`

## Required Request Fields (written by app)

- `id`: string
- `user_id`: string
- `style_id`: string
- `width`: number (meters)
- `height`: number (meters)
- `rotation_radians`: number
- `storage_provider`: `firebase` | `backblaze`
- `status`: `queued`
- `created_at`: ISO-8601 string
- `updated_at`: ISO-8601 string

## Worker Update Fields (written by backend)

- `status`: `processing` | `completed` | `failed`
- `updated_at`: ISO-8601 string
- `model_url`: optional public URL (preferred when available)
- `output_path`: optional object path (e.g. `models/window_123.glb`)
- `error_message`: optional error details

## URL Resolution Rules (app-side)

1. If `model_url` exists, app uses it directly.
2. If `model_url` is empty and `storage_provider=backblaze`, app builds URL:
   - `${BACKBLAZE_CDN_BASE_URL}/${output_path}`
3. For Firebase, worker should write `model_url` directly.

## Runtime Flags

- `AR_STORAGE_PROVIDER=firebase|backblaze`
- `BACKBLAZE_CDN_BASE_URL=https://assets.khirkiestimates.com`

Defaults:
- storage provider: `firebase`
- Backblaze base URL: `https://assets.khirkiestimates.com`
