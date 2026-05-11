"""Procedural window GLB generator API for Cloud Run / Modal / local dev.

Produces a small merged mesh (frame + glass) as GLB — suitable for model_viewer_plus.
Optional: upload to Firebase Cloud Storage and record metadata in Firestore (see README).
"""

from __future__ import annotations

import logging
import os


import uuid
from pathlib import Path

import numpy as np
import trimesh
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from starlette.responses import Response

from firebase_publish import firebase_publish_enabled, publish_glb

logger = logging.getLogger(__name__)

app = FastAPI(title="Window mesh API", version="0.1.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=os.environ.get("CORS_ALLOW_ORIGINS", "*").split(","),
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

OUTPUT_DIR = Path(os.environ.get("MESH_OUTPUT_DIR", "/tmp/window_meshes"))
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


class GenerateBody(BaseModel):
    width: float = Field(..., gt=0.1, le=10.0, description="Opening width in metres")
    height: float = Field(..., gt=0.1, le=10.0, description="Opening height in metres")
    style_id: str = Field(default="default", max_length=120)
    user_id: str = Field(default="", max_length=128)


def _style_rgb(style_id: str) -> np.ndarray:
    """Map style_id to opaque RGBA vertex color (simple hash for variety)."""
    h = abs(hash(style_id)) % (256 * 256 * 256)
    r = (h >> 16) & 0xFF
    g = (h >> 8) & 0xFF
    b = h & 0xFF
    # Keep in sensible green-grey range when default
    if style_id.strip().lower() == "default":
        return np.array([90, 120, 105, 255], dtype=np.uint8)
    return np.array([r, g, b, 255], dtype=np.uint8)


def _bar(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float) -> trimesh.Trimesh:
    mesh = trimesh.creation.box(extents=[sx, sy, sz])
    mesh.apply_translation([cx, cy, cz])
    return mesh


def build_window_scene(width: float, height: float, style_id: str) -> trimesh.Scene:
    """Four-sided frame plus a thin glass panel; all metres."""
    safe_w = float(width)
    safe_h = float(height)
    t = max(0.025, min(safe_w, safe_h) * 0.045)
    depth = max(0.045, min(safe_w, safe_h) * 0.07)
    hw, hh = safe_w / 2.0, safe_h / 2.0

    frame_parts = [
        _bar(0, hh + t / 2, 0, safe_w + 2 * t, t, depth),
        _bar(0, -hh - t / 2, 0, safe_w + 2 * t, t, depth),
        _bar(-hw - t / 2, 0, 0, t, safe_h + 2 * t, depth),
        _bar(hw + t / 2, 0, 0, t, safe_h + 2 * t, depth),
    ]
    frame_mesh = trimesh.util.concatenate(frame_parts)
    frame_rgba = np.tile(_style_rgb(style_id), (len(frame_mesh.vertices), 1))
    frame_mesh.visual = trimesh.visual.ColorVisuals(
        vertex_colors=frame_rgba.astype(np.uint8)
    )

    glass_thick = max(0.006, depth * 0.12)
    glass = trimesh.creation.box(
        extents=[safe_w * 0.94, safe_h * 0.94, glass_thick]
    )
    glass.apply_translation([0, 0, depth * 0.28])
    gcol = np.tile(np.array([180, 215, 255, 220], dtype=np.uint8), (len(glass.vertices), 1))
    glass.visual = trimesh.visual.ColorVisuals(vertex_colors=gcol)

    scene = trimesh.Scene()
    scene.add_geometry(frame_mesh, node_name="frame")
    scene.add_geometry(glass, node_name="glass")
    return scene


def export_glb_bytes(scene: trimesh.Scene) -> bytes:
    data = scene.export(file_type="glb")
    if isinstance(data, str):
        return Path(data).read_bytes()
    return data




@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.post("/v1/windows/generate")
def generate_window(body: GenerateBody) -> dict[str, str]:
    job_id = str(uuid.uuid4())
    out_path = OUTPUT_DIR / f"{job_id}.glb"
    glb_bytes: bytes
    try:
        scene = build_window_scene(body.width, body.height, body.style_id)
        glb_bytes = export_glb_bytes(scene)
        out_path.write_bytes(glb_bytes)
    except Exception as e:  # noqa: BLE001 — surface as 500 for ops
        logger.exception("mesh build failed")
        raise HTTPException(status_code=500, detail=str(e)) from e

    public_base = os.environ.get("PUBLIC_BASE_URL", "").rstrip("/")
    rel = f"/files/{out_path.name}"
    model_url = f"{public_base}{rel}" if public_base else rel

    if firebase_publish_enabled():
        try:
            fb = publish_glb(
                job_id=job_id,
                glb_bytes=glb_bytes,
                user_id=body.user_id,
                width=body.width,
                height=body.height,
                style_id=body.style_id,
            )
            model_url = fb.model_url
            return {
                "job_id": job_id,
                "model_url": model_url,
                "model_path": rel,
                "output_path": fb.storage_object_path,
                "storage_provider": "firebase",
            }
        except Exception:
            logger.exception(
                "Firebase publish failed; falling back to PUBLIC_BASE_URL / local path"
            )

    return {"job_id": job_id, "model_url": model_url, "model_path": rel}


@app.get("/files/{filename}")
def get_file(filename: str) -> Response:
    if ".." in filename or "/" in filename or "\\" in filename:
        raise HTTPException(status_code=400, detail="invalid path")
    if not filename.endswith(".glb"):
        raise HTTPException(status_code=400, detail="expected .glb")
    path = OUTPUT_DIR / filename
    if not path.is_file():
        raise HTTPException(status_code=404, detail="not found")
    body = path.read_bytes()
    return Response(
        content=body,
        media_type="model/gltf-binary",
        headers={
            "Content-Disposition": f'inline; filename="{filename}"',
            "Cache-Control": "public, max-age=31536000, immutable",
        },
    )


@app.on_event("startup")
def _startup() -> None:
    logging.basicConfig(level=logging.INFO)
