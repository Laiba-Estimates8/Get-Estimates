"""Upload generated GLBs to Firebase Cloud Storage and optionally record metadata in Firestore.

Binary assets belong in Cloud Storage — Firestore stores URLs and fields only."""

from __future__ import annotations

import logging
import os
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from typing import Any

logger = logging.getLogger(__name__)

_initialized_app: Any = None


def firebase_publish_enabled() -> bool:
    flag = os.environ.get("WINDOW_MESH_USE_FIREBASE", "").strip().lower()
    return flag in ("1", "true", "yes", "on")


def _sign_url_hours() -> int:
    raw = os.environ.get("WINDOW_MESH_FIREBASE_SIGN_URL_HOURS", "8760")
    try:
        return max(1, int(raw, 10))
    except ValueError:
        return 8760


def _storage_path_prefix() -> str:
    return os.environ.get("WINDOW_MESH_STORAGE_PATH_PREFIX", "window_meshes").strip(
        "/"
    )


def _firestore_collection() -> str | None:
    c = os.environ.get("WINDOW_MESH_FIRESTORE_COLLECTION", "window_mesh_generations")
    c = c.strip()
    return c if c else None


def _bucket_name() -> str:
    return (
        os.environ.get("FIREBASE_STORAGE_BUCKET")
        or os.environ.get("GCP_STORAGE_BUCKET")
        or ""
    ).strip()


def _ensure_app() -> Any:
    global _initialized_app
    if _initialized_app is not None:
        return _initialized_app

    import firebase_admin
    from firebase_admin import credentials

    bucket_name = _bucket_name()
    if not bucket_name:
        raise RuntimeError(
            "WINDOW_MESH_USE_FIREBASE is set but FIREBASE_STORAGE_BUCKET is empty"
        )

    cred_path = os.environ.get("GOOGLE_APPLICATION_CREDENTIALS", "").strip()
    if cred_path and os.path.isfile(cred_path):
        cred = credentials.Certificate(cred_path)
    else:
        cred = credentials.ApplicationDefault()

    opts = {"storageBucket": bucket_name}
    try:
        _initialized_app = firebase_admin.get_app(name="window-mesh-api")
    except ValueError:
        _initialized_app = firebase_admin.initialize_app(
            cred, opts, name="window-mesh-api"
        )

    return _initialized_app


@dataclass(frozen=True)
class FirebasePublishResult:
    """What the API returns after a successful Storage upload."""

    model_url: str
    storage_object_path: str
    bucket: str


def publish_glb(
    *,
    job_id: str,
    glb_bytes: bytes,
    user_id: str,
    width: float,
    height: float,
    style_id: str,
) -> FirebasePublishResult:
    from firebase_admin import firestore, storage

    app = _ensure_app()
    bucket_name = _bucket_name()
    blob_name = f"{_storage_path_prefix()}/{job_id}.glb"

    bucket = storage.bucket(bucket_name, app=app)
    blob = bucket.blob(blob_name)
    blob.upload_from_string(
        glb_bytes,
        content_type="model/gltf-binary",
    )
    expiry = datetime.now(timezone.utc) + timedelta(hours=_sign_url_hours())
    model_url = blob.generate_signed_url(
        expiration=expiry,
        version="v4",
        method="GET",
    )

    col = _firestore_collection()
    if col:
        db = firestore.client(app=app)
        now_iso = datetime.now(timezone.utc).isoformat()
        doc: dict[str, Any] = {
            "job_id": job_id,
            "user_id": user_id or "",
            "width": width,
            "height": height,
            "style_id": style_id,
            "model_url": model_url,
            "storage_bucket": bucket_name,
            "storage_object_path": blob_name,
            "storage_provider": "firebase",
            "updated_at": now_iso,
            "created_at": now_iso,
        }
        db.collection(col).document(job_id).set(doc)
        logger.info("Recorded window mesh job %s in Firestore %s", job_id, col)

    logger.info("Uploaded window mesh %s to gs://%s/%s", job_id, bucket_name, blob_name)
    return FirebasePublishResult(
        model_url=model_url,
        storage_object_path=blob_name,
        bucket=bucket_name,
    )
