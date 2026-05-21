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
                  className={slot.position === 1 ? "thumb active" : "thumb"}
                  onClick={() => !isUploading && onPreview?.(slot.id)}
                  title={`Preview · order ${slot.position}${slot.position === 1 ? " (cover)" : ""}`}
                >
                  <img src={slot.previewUrl} alt={`Product ${slot.position}`} loading="lazy" decoding="async" />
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
    </div>
  );
}
