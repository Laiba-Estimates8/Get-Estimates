import { useMemo } from "react";

/**
 * Hidden file input + trigger for saving a leaf category picture to Firestore `categories/{id}`.
 * @param {"overlay" | "inline"} layout — overlay = corner chip on style tiles; inline = sub-category list rows
 */
export default function CategoryStylePictureUpload({
  categoryDocId,
  uploading,
  disabled,
  onUpload,
  layout = "overlay",
}) {
  const inputId = useMemo(
    () => `cu-${String(categoryDocId).replace(/[^a-zA-Z0-9_-]/g, "_")}`,
    [categoryDocId],
  );

  if (!categoryDocId) return null;

  const input = (
    <input
      id={inputId}
      type="file"
      accept="image/*"
      className="sr-only"
      onChange={(e) => onUpload(e, categoryDocId)}
    />
  );

  if (layout === "inline") {
    return (
      <div className="flex flex-wrap items-center gap-2">
        {input}
        <button
          type="button"
          className="btn btn-outline text-xs font-semibold shrink-0"
          title="Upload picture"
          disabled={disabled || uploading}
          onClick={() => document.getElementById(inputId)?.click()}
        >
          {uploading ? "Saving…" : "Upload picture"}
        </button>
      </div>
    );
  }

  return (
    <>
      {input}
      <button
        type="button"
        className="opt-upload-picture"
        title="Upload picture"
        disabled={disabled || uploading}
        onClick={() => document.getElementById(inputId)?.click()}
      >
        <span className="sr-only">Upload picture</span>
        <span aria-hidden className="opt-upload-picture-glyph">
          {uploading ? "…" : "⤴"}
        </span>
      </button>
    </>
  );
}
