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
    <div className="flex min-w-0 flex-1 items-center gap-1.5">
      <span className="shrink-0 text-sm font-semibold tabular-nums text-[var(--admin-text-muted)]" aria-hidden>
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
        className="min-w-0 flex-1 bg-transparent px-1 py-0.5 text-sm font-semibold tabular-nums text-[var(--admin-text)] outline-none transition border border-transparent rounded-md focus:border-[rgba(30,111,159,0.45)] focus:ring-1 focus:ring-[rgba(30,111,159,0.15)] disabled:opacity-60"
        aria-label={`Price in ${label}`}
      />
      {showSave ? (
        <button
          type="button"
          className="inline-flex h-7 w-7 shrink-0 items-center justify-center rounded-md text-base leading-none text-[var(--admin-accent-strong)] hover:bg-[rgba(30,111,159,0.1)] focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-1 focus-visible:outline-[var(--admin-accent)]"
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
