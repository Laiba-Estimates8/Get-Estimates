# Window mesh API

FastAPI service that builds a **procedural window** (frame + glass) as **GLB** from width/height in metres.

## Run locally

```bash
cd services/window-mesh-api
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
export PUBLIC_BASE_URL=http://127.0.0.1:8787
uvicorn main:app --host 0.0.0.0 --port 8787
```

`POST /v1/windows/generate` with JSON:

```json
{ "width": 1.2, "height": 1.5, "style_id": "colonial_04", "user_id": "optional" }
```

Response includes `model_url` (absolute if `PUBLIC_BASE_URL` is set) or `model_path` for joining with your API host.

## Flutter app

Build / run the homeowner app with your machine-reachable base URL:

- **iOS Simulator (Mac):** `--dart-define=WINDOW_MESH_API_BASE_URL=http://127.0.0.1:8787`
- **Android emulator:** `--dart-define=WINDOW_MESH_API_BASE_URL=http://10.0.2.2:8787`
- **Physical device:** use your LAN IP or deployed HTTPS URL.

## Docker / Cloud Run

```bash
docker build -t window-mesh-api .
docker run -e PORT=8080 -e PUBLIC_BASE_URL=https://api.example.com -p 8080:8080 window-mesh-api
```

### Firebase (Cloud Storage + Firestore) instead of external object storage

GLB files are **not** stored in Firestore (size limits). This service uploads binaries to **Firebase Cloud Storage** and optionally writes a metadata document to **Firestore** (`model_url`, dimensions, etc.).

| Variable | Meaning |
|---------|---------|
| `WINDOW_MESH_USE_FIREBASE` | `1`/`true` to upload each GLB and return a signed HTTPS `model_url` |
| `FIREBASE_STORAGE_BUCKET` | GCS bucket name (same as Firebase console **Storage** bucket, e.g. `get-estimates-pk.firebasestorage.app`) |
| `GOOGLE_APPLICATION_CREDENTIALS` | Path to service account JSON *(local/dev)*; on Cloud Run use the default service account |
| `WINDOW_MESH_FIRESTORE_COLLECTION` | Collection id for metadata (default `window_mesh_generations`); set empty to skip Firestore writes |
| `WINDOW_MESH_STORAGE_PATH_PREFIX` | Storage object prefix (default `window_meshes`) |
| `WINDOW_MESH_FIREBASE_SIGN_URL_HOURS` | Signed URL lifetime in hours (default `8760` ≈ one year) |

The account needs **Storage object create** + (if Firestore enabled) write on the chosen collection.

When `WINDOW_MESH_USE_FIREBASE` is enabled, `/v1/windows/generate` adds `storage_provider=firebase`, `output_path=<object path>`, and **`model_url` points at Cloud Storage** (signed URL). If upload fails, the handler falls back to `PUBLIC_BASE_URL` + `/files/...`.

Without Firebase, behaviour is unchanged: files stay on disk and are served from `/files/{id}.glb`.

## Notes

- **Draco:** not applied in this minimal image; keeping triangle count low keeps files small (~100–400 KB typical).
- **AR measurement** in-app uses feet → metres conversion when launched from the window estimate screen; native ARCore measurement can be added separately.
