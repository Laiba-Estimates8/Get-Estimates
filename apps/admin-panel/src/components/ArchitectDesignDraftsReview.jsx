import React, { useCallback, useEffect, useState } from "react";
import {
  listArchitectDesignDrafts,
  updateArchitectDesignDraftStatus,
} from "../firebase/services";

const statusStyles = {
  pending: "bg-amber-500/10 text-amber-800 border-amber-500/20",
  approved: "bg-emerald-500/10 text-emerald-800 border-emerald-500/20",
  rejected: "bg-red-500/10 text-red-800 border-red-500/20",
};

export default function ArchitectDesignDraftsReview() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState("");
  const [error, setError] = useState("");

  const load = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      setItems(await listArchitectDesignDrafts());
    } catch (err) {
      setError(err?.message || "Architect designs could not be loaded.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    load();
  }, [load]);

  const updateStatus = async (item, status) => {
    setBusyId(item.id);
    setError("");
    try {
      await updateArchitectDesignDraftStatus(item.id, status, item.sourceCollection);
      setItems((current) =>
        current.map((row) => (row.id === item.id ? { ...row, status } : row)),
      );
    } catch (err) {
      setError(err?.message || "The architect design status could not be updated.");
    } finally {
      setBusyId("");
    }
  };

  return (
    <section className="rounded-[26px] border border-[var(--admin-border)] bg-[var(--admin-bg-glass-strong)] p-5 shadow-sm md:p-6">
      <div className="flex flex-col gap-3 md:flex-row md:items-start md:justify-between">
        <div>
          <div className="mb-2 flex items-center gap-2">
            <span className="rounded-full bg-emerald-500/12 px-2.5 py-1 text-[10px] font-black uppercase tracking-[0.16em] text-emerald-800">
              Architect
            </span>
            <span className="text-[11px] font-bold uppercase tracking-[0.16em] text-[var(--admin-text-muted)]">
              Approval queue
            </span>
          </div>
          <h3 className="m-0 text-xl font-black text-[var(--admin-text)]">
            Architect design drafts
          </h3>
          <p className="mt-1 text-sm text-[var(--admin-text-muted)]">
            Review the design, read its description, and decide whether it can be shown to homeowners.
          </p>
        </div>
        <button type="button" className="btn btn-outline" onClick={load} disabled={loading}>
          {loading ? "Loading…" : "Refresh"}
        </button>
      </div>

      {error ? (
        <div className="mt-4 rounded-xl border border-red-500/20 bg-red-500/10 p-3 text-sm text-red-800">
          {error}
        </div>
      ) : null}

      {!loading && !items.length ? (
        <div className="mt-5 rounded-2xl border border-dashed border-[var(--admin-border)] p-6 text-center text-sm text-[var(--admin-text-muted)]">
          No architect designs are waiting for review.
        </div>
      ) : (
        <div className="mt-5 grid gap-3 md:grid-cols-2">
          {items.map((item) => {
            const status = item.status === "draft" ? "pending" : item.status;
            const busy = busyId === item.id;
            return (
              <article
                key={item.id}
                className="flex min-h-[190px] flex-col justify-between gap-4 rounded-2xl border border-[var(--admin-border)] bg-white/60 p-4"
              >
                <div className="flex min-w-0 gap-3">
                  <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-emerald-500/10 text-xl">
                    📐
                  </div>
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <h4 className="m-0 truncate text-sm font-extrabold text-[var(--admin-text)]">
                        {item.title}
                      </h4>
                      <span className={"rounded-full border px-2 py-0.5 text-[10px] font-bold uppercase " + (statusStyles[status] || statusStyles.pending)}>
                        {status}
                      </span>
                    </div>
                    <p className="mt-1 text-xs text-[var(--admin-text-muted)]">
                      Architect UID: {item.architectUid || "Not available"}
                    </p>
                    <div className="mt-2 flex flex-wrap gap-1.5 text-[10px] font-bold uppercase tracking-wide">
                      {item.category ? (
                        <span className="rounded-full bg-emerald-500/10 px-2 py-1 text-emerald-800">
                          {item.category}
                        </span>
                      ) : null}
                      {item.assetUrls?.length > 1 ? (
                        <span className="rounded-full bg-slate-500/10 px-2 py-1 text-slate-700">
                          {item.assetUrls.length} images
                        </span>
                      ) : null}
                    </div>
                    <p className="mt-2 text-sm leading-relaxed text-[var(--admin-text-muted)]">
                      {item.description || "Description required before approval."}
                    </p>
                    {item.tags?.length || item.features?.length ? (
                      <p className="mt-2 text-xs text-[var(--admin-text-muted)]">
                        {[...(item.tags || []), ...(item.features || [])].join(" · ")}
                      </p>
                    ) : null}
                    {item.assetUrl ? (
                      <a
                        href={item.assetUrl}
                        target="_blank"
                        rel="noreferrer"
                        className="mt-2 inline-flex text-xs font-bold text-emerald-800 underline"
                      >
                        Open design
                      </a>
                    ) : null}
                  </div>
                </div>
                <div className="flex flex-wrap gap-2 md:justify-end">
                  <button
                    type="button"
                    className="btn btn-outline border-red-500/30 text-red-700"
                    disabled={busy || status === "rejected"}
                    onClick={() => updateStatus(item, "rejected")}
                  >
                    Reject
                  </button>
                  <button
                    type="button"
                    className="btn btn-primary"
                    disabled={busy || status === "approved"}
                    onClick={() => updateStatus(item, "approved")}
                  >
                    {busy ? "Saving…" : "Approve"}
                  </button>
                </div>
              </article>
            );
          })}
        </div>
      )}
    </section>
  );
}
