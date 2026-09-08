import { useCallback, useEffect, useMemo, useState } from "react";
import DraftImage from "../components/DraftImage.jsx";
import {
  countProductDrafts,
  deleteProductDraft,
  listProductDrafts,
  restoreProductDraft,
} from "../firebase/services";
import { toFriendlyError } from "../utils/format";

const TRASH_PAGE_LIMIT = 1000;

function TrashIcon({ className = "h-5 w-5" }) {
  return (
    <svg className={className} viewBox="0 0 24 24" fill="none" aria-hidden="true">
      <path d="M4 7h16M9 7V4h6v3M6.5 7l.8 13h9.4l.8-13M10 11v5M14 11v5" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

function formatTrashDate(timestamp) {
  if (!timestamp) return "Recently moved";
  return new Intl.DateTimeFormat("en-PK", { dateStyle: "medium", timeStyle: "short" }).format(new Date(timestamp));
}

export default function TrashPage() {
  const [items, setItems] = useState([]);
  const [total, setTotal] = useState(0);
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState("");
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");
  const [success, setSuccess] = useState("");

  const loadTrash = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const [rows, count] = await Promise.all([
        listProductDrafts(TRASH_PAGE_LIMIT, { status: "trash" }),
        countProductDrafts({ status: "trash" }),
      ]);
      setItems(rows);
      setTotal(count);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load Trash."));
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadTrash();
  }, [loadTrash]);

  const visibleItems = useMemo(() => {
    const needle = query.trim().toLowerCase();
    if (!needle) return items;
    return items.filter((item) => [item.title, item.category, item.subCategory]
      .some((value) => String(value ?? "").toLowerCase().includes(needle)));
  }, [items, query]);

  const restore = async (item) => {
    setBusyId(item.sourceDocId);
    setError("");
    setSuccess("");
    try {
      await restoreProductDraft(item.sourceDocId, { status: "draft" });
      setItems((current) => current.filter((row) => row.sourceDocId !== item.sourceDocId));
      setTotal((count) => Math.max(0, count - 1));
      setSuccess(`"${item.title || "Untitled"}" restored to Drafts.`);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to restore design."));
    } finally {
      setBusyId("");
    }
  };

  const permanentlyDelete = async (item) => {
    if (!window.confirm(`Permanently delete "${item.title || "Untitled"}"? This cannot be undone.`)) return;
    setBusyId(item.sourceDocId);
    setError("");
    setSuccess("");
    try {
      await deleteProductDraft(item.sourceDocId, item.storagePath);
      setItems((current) => current.filter((row) => row.sourceDocId !== item.sourceDocId));
      setTotal((count) => Math.max(0, count - 1));
      setSuccess(`"${item.title || "Untitled"}" permanently deleted.`);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to permanently delete design."));
    } finally {
      setBusyId("");
    }
  };

  return (
    <section className="min-w-0 space-y-5">
      <header className="flex flex-col gap-4 rounded-3xl border border-[var(--admin-border)] bg-white p-5 shadow-sm sm:flex-row sm:items-center sm:justify-between">
        <div className="flex items-start gap-3">
          <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-red-50 text-red-700"><TrashIcon /></span>
          <div>
            <p className="m-0 text-xs font-bold uppercase tracking-[0.16em] text-red-700">Recovery area</p>
            <h2 className="m-0 mt-1 text-2xl font-black tracking-tight text-[var(--admin-text)]">Trash</h2>
            <p className="m-0 mt-1 text-sm text-[var(--admin-text-muted)]">Restore designs to Drafts or permanently remove them.</p>
          </div>
        </div>
        <div className="flex items-center gap-3">
          <span className="rounded-xl bg-slate-100 px-3 py-2 text-sm font-semibold text-[var(--admin-text)]">{total} trashed</span>
          <button type="button" className="btn btn-outline" onClick={loadTrash} disabled={loading}>Refresh</button>
        </div>
      </header>

      {error ? <p className="m-0 rounded-xl border border-red-200 bg-red-50 px-4 py-3 text-sm text-red-700">{error}</p> : null}
      {success ? <p className="m-0 rounded-xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-800">{success}</p> : null}

      <label className="block max-w-xl text-xs font-bold uppercase tracking-wider text-[var(--admin-text-muted)]">
        Search Trash
        <input
          type="search"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder="Search title or category"
          className="mt-2 w-full rounded-xl border border-[var(--admin-border)] bg-white px-4 py-3 text-sm font-normal normal-case tracking-normal text-[var(--admin-text)] outline-none focus:border-[var(--admin-accent)]"
        />
      </label>

      {loading ? (
        <div className="flex justify-center py-20"><span className="h-10 w-10 animate-spin rounded-full border-4 border-slate-200 border-t-[var(--admin-accent)]" aria-label="Loading Trash" /></div>
      ) : visibleItems.length === 0 ? (
        <div className="rounded-3xl border border-dashed border-[var(--admin-border)] bg-white/70 px-5 py-16 text-center">
          <TrashIcon className="mx-auto h-10 w-10 text-[var(--admin-text-muted)]" />
          <h3 className="mt-3 text-lg font-bold text-[var(--admin-text)]">{query ? "No matching designs" : "Trash is empty"}</h3>
          <p className="text-sm text-[var(--admin-text-muted)]">{query ? "Try a different search." : "Designs moved from Drafts will appear here."}</p>
        </div>
      ) : (
        <div className="grid grid-cols-1 gap-4 md:grid-cols-2 xl:grid-cols-3">
          {visibleItems.map((item) => {
            const busy = busyId === item.sourceDocId;
            return (
              <article key={item.id} className="overflow-hidden rounded-3xl border border-[var(--admin-border)] bg-white shadow-sm">
                <div className="aspect-[16/10] bg-slate-100">
                  {item.imageUrl ? <DraftImage src={item.imageUrl} alt="" className="h-full w-full object-cover" loading="lazy" /> : <div className="flex h-full items-center justify-center text-sm text-[var(--admin-text-muted)]">No image</div>}
                </div>
                <div className="space-y-3 p-4">
                  <div>
                    <h3 className="m-0 line-clamp-1 text-base font-black text-[var(--admin-text)]">{item.title || "Untitled Design"}</h3>
                    <p className="m-0 mt-1 text-xs text-[var(--admin-text-muted)]">{[item.category, item.subCategory].filter(Boolean).join(" · ") || "Uncategorized"}</p>
                    <p className="m-0 mt-2 text-xs text-[var(--admin-text-muted)]">Moved {formatTrashDate(item.trashedAtMs)}</p>
                  </div>
                  <div className="grid grid-cols-2 gap-2 border-t border-[var(--admin-border)] pt-3">
                    <button type="button" className="btn btn-accent" onClick={() => restore(item)} disabled={busy}>Restore</button>
                    <button type="button" className="btn btn-danger" onClick={() => permanentlyDelete(item)} disabled={busy}>Delete forever</button>
                  </div>
                </div>
              </article>
            );
          })}
        </div>
      )}
    </section>
  );
}
