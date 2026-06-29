import { useCallback, useEffect, useMemo, useRef, useState } from "react";

/**
 * Product image picker with drag–drop, per-image display order (1 = cover / first slide),
 * remove, preview, and optional upload progress (per-image + overall).
 *
 * Upload progress keys must match stable ids passed as `uploadProgressKeys` from the parent
 * (e.g. slot id) so bars align with thumbnails regardless of sort order.
 */
export default function ProductImagesField({
  inputId,
  slots,
  onAddFiles,
  onRemove,
  onPositionChange,
  onReplaceFile,
  onPreview,
  disabled = false,
  maxFileBytes = 2 * 1024 * 1024,
  uploadProgress = {},
  uploadErrors = {},
  isUploading = false,
  overallUploadPercent = 0,
  showOverallUploadProgress = false,
  /** Architecture layout plans — toggle paywall blur in homeowner app until purchase. */
  showLayoutPlanLockToggle = false,
  isLayoutLocked = () => false,
  onToggleLayoutLock,
}) {
  const slotsRef = useRef(slots);
  slotsRef.current = slots;

  useEffect(() => {
    return () => {
      const list = slotsRef.current;
      for (const s of list) {
        const u = s?.previewUrl;
        if (typeof u !== "string" || !u.startsWith("blob:")) continue;
        try {
          URL.revokeObjectURL(u);
        } catch {
          // ignore
        }
      }
    };
  }, []);

  const [dragDepth, setDragDepth] = useState(0);
  const [replaceDragSlotId, setReplaceDragSlotId] = useState("");
  const [draggedSlotId, setDraggedSlotId] = useState("");
  const [pointerDragSlotId, setPointerDragSlotId] = useState("");
  const [pointerDragGhost, setPointerDragGhost] = useState(null);
  const [suppressPreviewSlotId, setSuppressPreviewSlotId] = useState("");
  const pointerDragRef = useRef({ id: "", startX: 0, startY: 0, moved: false });
  const dragging = dragDepth > 0;

  const sorted = [...slots].sort(
    (a, b) => a.position - b.position || String(a.id).localeCompare(String(b.id)),
  );
  const n = sorted.length;

  const stopNavigate = useCallback((e) => {
    e.preventDefault();
    e.stopPropagation();
  }, []);

  const onDragEnter = useCallback(
    (e) => {
      stopNavigate(e);
      if (disabled || isUploading) return;
      setDragDepth((d) => d + 1);
    },
    [disabled, isUploading, stopNavigate],
  );

  const onDragOver = useCallback(
    (e) => {
      stopNavigate(e);
      if (disabled || isUploading) {
        if (e.dataTransfer) e.dataTransfer.dropEffect = "none";
      } else if (e.dataTransfer) {
        e.dataTransfer.dropEffect = "copy";
      }
    },
    [disabled, isUploading, stopNavigate],
  );

  const onDragLeave = useCallback(
    (e) => {
      stopNavigate(e);
      if (disabled || isUploading) return;
      setDragDepth((d) => Math.max(0, d - 1));
    },
    [disabled, isUploading, stopNavigate],
  );

  const onDrop = useCallback(
    (e) => {
      stopNavigate(e);
      if (disabled || isUploading) return;
      setDragDepth(0);
      const files = Array.from(e.dataTransfer?.files ?? []).filter(Boolean);
      if (!files.length) return;
      onAddFiles(files);
    },
    [disabled, isUploading, onAddFiles, stopNavigate],
  );

  const moveSlotToTarget = useCallback(
    (draggedId, targetId) => {
      if (!draggedId || !targetId || draggedId === targetId) return;
      const target = slotsRef.current.find((slot) => slot.id === targetId);
      if (!target) return;
      onPositionChange(draggedId, target.position);
    },
    [onPositionChange],
  );

  const updatePointerDrag = useCallback((event) => {
    const drag = pointerDragRef.current;
    if (!drag.id) return;
    const dx = Math.abs(event.clientX - drag.startX);
    const dy = Math.abs(event.clientY - drag.startY);
    const moved = drag.moved || dx > 5 || dy > 5;
    if (moved !== drag.moved) {
      pointerDragRef.current = { ...drag, moved };
    }
    setPointerDragGhost({ x: event.clientX, y: event.clientY });
    const target = document
      .elementFromPoint(event.clientX, event.clientY)
      ?.closest?.("[data-product-image-slot-id]");
    const targetId = target?.getAttribute?.("data-product-image-slot-id") ?? drag.id;
    setReplaceDragSlotId(targetId);
  }, []);

  const finishPointerDrag = useCallback(
    (event) => {
      const drag = pointerDragRef.current;
      if (!drag.id) return;
      const target = document
        .elementFromPoint(event.clientX, event.clientY)
        ?.closest?.("[data-product-image-slot-id]");
      const targetId = target?.getAttribute?.("data-product-image-slot-id") ?? "";
      if (drag.moved) {
        setSuppressPreviewSlotId(drag.id);
        window.setTimeout(() => setSuppressPreviewSlotId(""), 0);
        moveSlotToTarget(drag.id, targetId);
      }
      pointerDragRef.current = { id: "", startX: 0, startY: 0, moved: false };
      setPointerDragSlotId("");
      setPointerDragGhost(null);
      setReplaceDragSlotId("");
    },
    [moveSlotToTarget],
  );

  useEffect(() => {
    if (!pointerDragSlotId) return undefined;
    window.addEventListener("pointermove", updatePointerDrag);
    window.addEventListener("pointerup", finishPointerDrag);
    window.addEventListener("pointercancel", finishPointerDrag);
    return () => {
      window.removeEventListener("pointermove", updatePointerDrag);
      window.removeEventListener("pointerup", finishPointerDrag);
      window.removeEventListener("pointercancel", finishPointerDrag);
    };
  }, [finishPointerDrag, pointerDragSlotId, updatePointerDrag]);

  const onThumbPointerDown = useCallback(
    (e, slotId) => {
      if (disabled || isUploading || e.button !== 0) return;
      pointerDragRef.current = { id: slotId, startX: e.clientX, startY: e.clientY, moved: false };
      setPointerDragSlotId(slotId);
      setPointerDragGhost({ x: e.clientX, y: e.clientY });
      setReplaceDragSlotId(slotId);
    },
    [disabled, isUploading],
  );

  const onThumbPointerMove = useCallback((e) => {
    const drag = pointerDragRef.current;
    if (!drag.id || drag.moved) return;
    const dx = Math.abs(e.clientX - drag.startX);
    const dy = Math.abs(e.clientY - drag.startY);
    if (dx > 5 || dy > 5) {
      pointerDragRef.current = { ...drag, moved: true };
    }
  }, []);

  const onThumbPointerEnter = useCallback(
    (slotId) => {
      if (!pointerDragSlotId || disabled || isUploading) return;
      setReplaceDragSlotId(slotId);
    },
    [disabled, isUploading, pointerDragSlotId],
  );

  const onThumbDragStart = useCallback(
    (e, slotId) => {
      if (disabled || isUploading) return;
      setDraggedSlotId(slotId);
      if (e.dataTransfer) {
        e.dataTransfer.effectAllowed = "move";
        e.dataTransfer.setData("text/plain", slotId);
        e.dataTransfer.setData("application/x-product-image-slot", slotId);
      }
    },
    [disabled, isUploading],
  );

  const onThumbDragEnd = useCallback(() => {
    setDraggedSlotId("");
    setReplaceDragSlotId("");
  }, []);

  const onThumbDragEnter = useCallback(
    (e, slotId) => {
      stopNavigate(e);
      if (disabled || isUploading) return;
      setReplaceDragSlotId(slotId);
    },
    [disabled, isUploading, stopNavigate],
  );

  const onThumbDragOver = useCallback(
    (e) => {
      stopNavigate(e);
      if (disabled || isUploading) {
        if (e.dataTransfer) e.dataTransfer.dropEffect = "none";
      } else if (e.dataTransfer) {
        const hasFiles = Array.from(e.dataTransfer.types ?? []).includes("Files");
        e.dataTransfer.dropEffect = hasFiles ? "copy" : "move";
      }
    },
    [disabled, isUploading, stopNavigate],
  );

  const onThumbDragLeave = useCallback(
    (e, slotId) => {
      stopNavigate(e);
      if (disabled || isUploading) return;
      const nextTarget = e.relatedTarget;
      if (nextTarget instanceof Node && e.currentTarget.contains(nextTarget)) return;
      setReplaceDragSlotId((current) => (current === slotId ? "" : current));
    },
    [disabled, isUploading, stopNavigate],
  );

  const onThumbDrop = useCallback(
    (e, slotId) => {
      stopNavigate(e);
      if (disabled || isUploading) return;
      setReplaceDragSlotId("");
      const file = Array.from(e.dataTransfer?.files ?? []).find(Boolean);
      if (file) {
        onReplaceFile?.(slotId, file);
        return;
      }
      const draggedId =
        e.dataTransfer?.getData("application/x-product-image-slot") ||
        e.dataTransfer?.getData("text/plain") ||
        draggedSlotId;
      if (!draggedId || draggedId === slotId) return;
      const target = slotsRef.current.find((slot) => slot.id === slotId);
      if (!target) return;
      onPositionChange(draggedId, target.position);
    },
    [disabled, draggedSlotId, isUploading, onPositionChange, onReplaceFile, stopNavigate],
  );

  function openPicker() {
    if (disabled || isUploading) return;
    document.getElementById(inputId)?.click();
  }

  const safeOverall = useMemo(
    () => Math.min(100, Math.max(0, Number(overallUploadPercent) || 0)),
    [overallUploadPercent],
  );

  return (
    <div className="photo-upload">
      <input
        id={inputId}
        className="photo-input"
        type="file"
        accept="image/png,image/jpeg"
        multiple
        disabled={disabled || isUploading}
        title={`PNG or JPG, max ${Math.round(maxFileBytes / (1024 * 1024))} MB per file`}
        onChange={(ev) => {
          if (disabled || isUploading) return;
          const picked = Array.from(ev.target.files ?? []);
          if (ev.target) ev.target.value = "";
          if (picked.length) onAddFiles(picked);
        }}
      />

      <div className="photo-gallery-strip">
        <div className="photo-main">
          <div
            role="button"
            tabIndex={0}
            className={[
              "photo-plus photo-drop-zone",
              dragging ? "photo-drop-zone--drag" : "",
              isUploading ? "photo-drop-zone--uploading" : "",
            ]
              .filter(Boolean)
              .join(" ")}
            onClick={openPicker}
            onKeyDown={(e) => {
              if (e.key === "Enter" || e.key === " ") {
                e.preventDefault();
                openPicker();
              }
            }}
            onDragEnter={onDragEnter}
            onDragOver={onDragOver}
            onDragLeave={onDragLeave}
            onDrop={onDrop}
            aria-disabled={disabled || isUploading}
          >
            <div className="photo-plus-inner">
              <span className="photo-plus-icon">＋</span>
              <span className="photo-plus-text">{dragging ? "Drop images" : "Add photos"}</span>
              <span className="photo-plus-sub">PNG/JPG · drag & drop or click · max 2 MB</span>
            </div>
          </div>
        </div>

        {showOverallUploadProgress ? (
          <div className="overall-progress-wrap overall-progress-span">
            <div className="overall-progress-header">
              <span>Uploading images...</span>
              <span>{safeOverall}%</span>
            </div>
            <div className="overall-progress-track">
              <div className="overall-progress-fill" style={{ width: `${safeOverall}%` }} />
            </div>
          </div>
        ) : null}

        <div className="photo-thumbs photo-thumbs--product">
          {sorted.map((slot, idx) => {
            const p = uploadProgress[slot.id];
            const errMsg = uploadErrors[slot.id];
            return (
              <div key={slot.id} className="photo-thumb-slot">
                <button
                  type="button"
                  className="photo-thumb-remove"
                  aria-label={`Remove image ${idx + 1}`}
                  title="Remove"
                  disabled={disabled || isUploading}
                  onClick={(e) => {
                    e.stopPropagation();
                    onRemove(slot.id);
                  }}
                >
                  ×
                </button>
                <label className="photo-thumb-pos-label">
                  <span className="sr-only">Display order</span>
                  <select
                    className="photo-thumb-pos-select"
                    value={slot.position}
                    disabled={disabled || isUploading}
                    onChange={(e) =>
                      onPositionChange(slot.id, Number.parseInt(e.target.value, 10) || 1)
                    }
                    onClick={(e) => e.stopPropagation()}
                    aria-label={`Position for image ${idx + 1}`}
                  >
                    {Array.from({ length: n }, (_, i) => i + 1).map((pos) => (
                      <option key={pos} value={pos}>
                        {pos}
                      </option>
                    ))}
                  </select>
                </label>
                <button
                  type="button"
                  className={[
                    "thumb",
                    slot.position === 1 ? "active" : "",
                    pointerDragSlotId === slot.id ? "photo-thumb-drag-source" : "",
                    replaceDragSlotId === slot.id ? "photo-thumb-replace-target" : "",
                  ]
                    .filter(Boolean)
                    .join(" ")}
                  data-product-image-slot-id={slot.id}
                  draggable={!disabled && !isUploading}
                  onClick={(e) => {
                    if (suppressPreviewSlotId === slot.id) {
                      e.preventDefault();
                      return;
                    }
                    if (!isUploading) onPreview?.(slot.id);
                  }}
                  onPointerDown={(e) => onThumbPointerDown(e, slot.id)}
                  onPointerMove={onThumbPointerMove}
                  onPointerEnter={() => onThumbPointerEnter(slot.id)}
                  onDragStart={(e) => onThumbDragStart(e, slot.id)}
                  onDragEnd={onThumbDragEnd}
                  onDragEnter={(e) => onThumbDragEnter(e, slot.id)}
                  onDragOver={onThumbDragOver}
                  onDragLeave={(e) => onThumbDragLeave(e, slot.id)}
                  onDrop={(e) => onThumbDrop(e, slot.id)}
                  title={`Preview · drag to reorder · drop an image to replace · order ${slot.position}${slot.position === 1 ? " (cover)" : ""}`}
                >
                  <img
                    src={slot.previewUrl}
                    alt={`Product ${slot.position}`}
                    loading="lazy"
                    decoding="async"
                    draggable={false}
                  />
                  {replaceDragSlotId === slot.id ? (
                    <span className="photo-thumb-replace-hint">Move / Replace</span>
                  ) : null}
                  {p !== undefined && p < 100 ? (
                    <div className="upload-progress-bar-wrap">
                      <div
                        className="upload-progress-bar-fill"
                        style={{ width: `${p}%` }}
                        aria-hidden
                      />
                      <span className="upload-progress-label">{p}%</span>
                    </div>
                  ) : null}
                  {p === 100 ? (
                    <div className="upload-progress-done" aria-hidden>
                      ✓
                    </div>
                  ) : null}
                  {errMsg ? (
                    <div className="upload-error-overlay" role="status" title={errMsg}>
                      <span className="upload-error-icon" aria-hidden>
                        ⚠
                      </span>
                      <span className="upload-error-text">Failed</span>
                    </div>
                  ) : null}
                </button>
                {slot.position === 1 ? (
                  <span className="photo-thumb-cover-badge">Cover</span>
                ) : null}
                {showLayoutPlanLockToggle && typeof onToggleLayoutLock === "function" ? (
                  <button
                    type="button"
                    className="photo-thumb-lock-toggle"
                    title={
                      isLayoutLocked(slot.id)
                        ? "Locked: homeowner sees blur until checkout payment"
                        : "Unlocked: layout visible before purchase"
                    }
                    aria-pressed={isLayoutLocked(slot.id)}
                    aria-label={
                      isLayoutLocked(slot.id) ? "Layout locked for purchase gate" : "Layout visible without purchase gate"
                    }
                    disabled={disabled || isUploading}
                    onClick={(e) => {
                      e.stopPropagation();
                      onToggleLayoutLock(slot.id);
                    }}
                  >
                    {isLayoutLocked(slot.id) ? "🔒" : "🔓"}
                  </button>
                ) : null}
              </div>
            );
          })}
        </div>
      </div>
      {pointerDragSlotId && pointerDragGhost ? (
        <div
          className="photo-thumb-drag-ghost"
          style={{
            left: pointerDragGhost.x,
            top: pointerDragGhost.y,
          }}
          aria-hidden
        >
          {(() => {
            const draggedSlot = slotsRef.current.find((slot) => slot.id === pointerDragSlotId);
            return draggedSlot?.previewUrl ? (
              <img src={draggedSlot.previewUrl} alt="" draggable={false} />
            ) : null;
          })()}
        </div>
      ) : null}
    </div>
  );
}
