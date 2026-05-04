import { useEffect, useState } from "react";
import { updateCategoryPrice } from "../firebase/services";
import {
  formatPkrInputChange,
  formattedPkrToNumber,
  isPkrDirty,
  numberToFormattedPkr,
} from "../utils/pkrInputFormat.js";

/**
 * Inline PKR price editor for category cards: transparent input, comma formatting, save on blur or ✓ when dirty.
 */
export default function CategoryCardPriceField({
  categoryDocId,
  savedPrice,
  disabled,
  onSaved,
  label = "PKR",
  /** Narrow style tiles (128px) — smaller type and tighter layout */
  compact = false,
}) {
  const [display, setDisplay] = useState(() => numberToFormattedPkr(savedPrice));
  const [dirty, setDirty] = useState(false);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    setDisplay(numberToFormattedPkr(savedPrice));
    setDirty(false);
  }, [categoryDocId, savedPrice]);

  function handleChange(e) {
    const next = formatPkrInputChange(e.target.value);
    setDisplay(next);
    setDirty(isPkrDirty(next, savedPrice));
  }

  async function persist() {
    if (!dirty || saving || !categoryDocId) return;
    const num = formattedPkrToNumber(display);
    try {
      setSaving(true);
      await updateCategoryPrice(categoryDocId, num);
      setDirty(false);
      onSaved?.(categoryDocId, num);
    } catch (err) {
      window.alert(err instanceof Error ? err.message : "Could not save price.");
    } finally {
      setSaving(false);
    }
  }

  const showSave = dirty && !saving;
  const busy = disabled || saving;

  return (
    <div
      className={
        compact
          ? "flex w-full min-w-0 flex-wrap items-center gap-0.5"
          : "flex min-w-0 flex-1 items-center gap-1.5"
      }
    >
      <span
        className={`shrink-0 font-semibold tabular-nums text-[var(--admin-text-muted)] ${
          compact ? "text-[11px]" : "text-sm"
        }`}
        aria-hidden
      >
        {label}
      </span>
      <input
        type="text"
        inputMode="numeric"
        autoComplete="off"
        placeholder="—"
        disabled={busy}
        value={display}
        onChange={handleChange}
        onBlur={persist}
        className={`min-w-0 flex-1 bg-transparent font-semibold tabular-nums text-[var(--admin-text)] outline-none transition border border-transparent rounded-md focus:border-[rgba(30,111,159,0.45)] focus:ring-1 focus:ring-[rgba(30,111,159,0.15)] disabled:opacity-60 ${
          compact ? "px-0.5 py-px text-[11px]" : "px-1 py-0.5 text-sm"
        }`}
        aria-label={`Price in ${label}`}
      />
      {showSave ? (
        <button
          type="button"
          className={`inline-flex shrink-0 items-center justify-center rounded-md text-sm leading-none text-[var(--admin-accent-strong)] hover:bg-[rgba(30,111,159,0.1)] focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-1 focus-visible:outline-[var(--admin-accent)] ${
            compact ? "h-5 w-5" : "h-7 w-7 text-base"
          }`}
          title="Save price"
          aria-label="Save price"
          onMouseDown={(e) => e.preventDefault()}
          onClick={() => void persist()}
        >
          ✓
        </button>
      ) : null}
      {saving ? (
        <span className="shrink-0 text-xs text-[var(--admin-text-muted)]" aria-live="polite">
          …
        </span>
      ) : null}
    </div>
  );
}
