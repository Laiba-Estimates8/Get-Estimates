import { useEffect, useMemo, useState } from "react";
import {
  getBidProjectResponses,
  getBidProjects,
  getInspirationProductPreviewUrl,
  listFabricators,
  submitBidProjectResponse,
} from "../firebase/services";
import { formatDate } from "../utils/format";

function formatPkr(value) {
  if (value == null || Number.isNaN(Number(value))) return "—";
  try {
    return new Intl.NumberFormat("en-PK", { maximumFractionDigits: 0 }).format(Number(value));
  } catch {
    return String(value);
  }
}

function firstString(obj, keys, fallback = "—") {
  for (const key of keys) {
    const v = obj?.[key];
    if (typeof v === "string" && v.trim()) return v.trim();
  }
  return fallback;
}

function openingKindLabel(w) {
  const raw = String(w?.window_type_id ?? w?.windowTypeId ?? "").toLowerCase();
  if (raw.includes("hinge")) return "Hinged";
  if (raw.includes("fixed")) return "Fixed";
  return "Sliding";
}

function glazingLabelFromRow(w) {
  const raw = w?.glazing_index;
  const g = typeof raw === "number" ? raw : parseInt(String(raw ?? ""), 10);
  return Number.isNaN(g) || g === 0 ? "Single" : "Double";
}

function glassTypeDisplay(raw) {
  const t = String(raw ?? "").trim();
  if (!t) return "—";
  const lower = t.toLowerCase();
  if (lower.includes("non") && lower.includes("tamper")) return "Non-tempered";
  if (lower.includes("tamper") || lower === "tempered") return "Tempered";
  return t;
}

function windowDimsLine(w) {
  const wt = String(w?.widthText ?? "").trim();
  const ht = String(w?.heightText ?? "").trim();
  if (wt && ht) return `${wt} × ${ht}`;
  const wv = String(w?.width ?? "").trim();
  const hv = String(w?.height ?? "").trim();
  if (wv && hv) return `${wv} × ${hv}`;
  return "—";
}

function meshYesFromRow(w) {
  const raw = w?.has_mesh ?? w?.mesh;
  if (typeof raw === "boolean") return raw;
  const s = String(raw ?? "").toLowerCase();
  return s === "true" || s === "yes" || s === "1";
}

function panelCountStr(w) {
  const raw = w?.window_panel_count ?? w?.panel_count ?? w?.windowPanelCount;
  if (typeof raw === "number") return String(raw);
  const p = parseInt(String(raw ?? ""), 10);
  return Number.isNaN(p) ? "—" : String(p);
}

/**
 * Converts estimatePayload JSON to readable lines (aligned with homeowner marketplace / bids UI).
 */
function estimatePayloadToReadableText(scope, ep) {
  if (!ep || typeof ep !== "object") return "No estimate payload.";
  const lines = [];
  const s = String(scope || "").trim();

  if (s === "windows") {
    lines.push(`Material: ${ep.materialType ?? "—"}`);
    if (ep.folderIconId) lines.push(`Folder icon: ${String(ep.folderIconId)}`);
    if (ep.budgetPkr != null && ep.budgetPkr !== "") {
      const n = Number(ep.budgetPkr);
      if (!Number.isNaN(n)) lines.push(`Budget (PKR): ${formatPkr(n)}`);
    }
    const we = Array.isArray(ep.windowEstimates) ? ep.windowEstimates : [];
    let origin = "";
    for (const r of we) {
      const m = String(r?.material_origin ?? "").trim();
      if (m) {
        origin = m;
        break;
      }
    }
    if (origin) lines.push(`UPVC material origin: ${origin}`);
    let company = "";
    for (const r of we) {
      const c = String(r?.company ?? "").trim();
      if (c) {
        company = c;
        break;
      }
    }
    if (company) lines.push(`Aluminum company: ${company}`);
    lines.push("");

    const names = Array.isArray(ep.windowNames) ? ep.windowNames : [];
    const n = Math.max(names.length, we.length);
    for (let i = 0; i < n; i++) {
      const w = we[i] ?? {};
      const title = names[i]?.trim() || `Window ${i + 1}`;
      lines.push(`— ${title} —`);
      lines.push(`  Dimensions: ${windowDimsLine(w)}`);
      lines.push(`  Window type: ${openingKindLabel(w)}`);
      lines.push(`  Frame width: ${String(w.frame_width ?? "—")}`);
      lines.push(`  Gauge: ${String(w.gauge ?? "—")}`);
      lines.push(`  Glazing: ${glazingLabelFromRow(w)}`);
      lines.push(`  Glass type: ${glassTypeDisplay(w.glass_type)}`);
      lines.push(`  Glass thickness: ${String(w.glass_thickness ?? "—")}`);
      lines.push(`  Frame color index: ${String(w.frame_color_index ?? "—")}`);
      lines.push(`  Glass color index: ${String(w.glass_color_index ?? "—")}`);
      lines.push(`  Mesh: ${meshYesFromRow(w) ? "Yes" : "No"}`);
      lines.push(`  Panels: ${panelCountStr(w)}`);
      if (w.is_georgian_bar_enabled === true) lines.push(`  Georgian bar: Yes`);
      if (w.inspiration_product_id) lines.push(`  Inspiration product ID: ${String(w.inspiration_product_id)}`);
      if (w.total != null && !Number.isNaN(Number(w.total))) {
        lines.push(`  Line total (PKR): ${formatPkr(Number(w.total))}`);
      }
      lines.push("");
    }
  } else if (s.includes("wardrobe") || s.includes("panels")) {
    lines.push(`Flow: ${String(ep.flowLabel ?? "—")}`);
    lines.push(`Length: ${String(ep.lengthText ?? "—")}`);
    lines.push(`Height: ${String(ep.heightText ?? "—")}`);
    lines.push(`Panels: ${ep.panelCount != null ? String(ep.panelCount) : "—"}`);
    if (ep.folderIconId) lines.push(`Folder icon: ${String(ep.folderIconId)}`);
    if (ep.budgetPkr != null && ep.budgetPkr !== "") {
      const n = Number(ep.budgetPkr);
      if (!Number.isNaN(n)) lines.push(`Budget (PKR): ${formatPkr(n)}`);
    }
  } else {
    lines.push(`Scope: ${s || "—"}`);
    for (const [k, v] of Object.entries(ep)) {
      if (v == null) continue;
      if (typeof v === "object") {
        const hint = Array.isArray(v) ? `${v.length} items` : "nested fields";
        lines.push(`${k}: (${hint})`);
      } else {
        lines.push(`${k}: ${v}`);
      }
    }
  }

  return lines.join("\n").trim() || "—";
}

/** Mirrors homeowner “Proposals & Bids” estimate summary (scope + payload). */
function EstimateScopeSummary({ scope, raw }) {
  const ep = raw?.estimatePayload;
  if (!ep || typeof ep !== "object") {
    return <p className="muted small">No estimate payload on file.</p>;
  }
  const s = String(scope || "").trim();
  if (s === "windows") {
    const mt = ep.materialType ?? "—";
    const names = Array.isArray(ep.windowNames) ? ep.windowNames : [];
    const we = Array.isArray(ep.windowEstimates) ? ep.windowEstimates : [];
    const n = Math.max(names.length, we.length);
    return (
      <div className="bid-estimate-summary">
        <p className="bid-estimate-line">
          <strong>Material:</strong> {mt}
        </p>
        <p className="bid-estimate-line">
          <strong>Windows:</strong> {n || "—"}
        </p>
        {n > 0 ? (
          <ul className="bid-window-list">
            {Array.from({ length: n }, (_, i) => {
              const w = we[i] ?? {};
              const title = names[i]?.trim() || `Window ${i + 1}`;
              const dim = `${String(w?.widthText ?? w?.width ?? "—")} × ${String(w?.heightText ?? w?.height ?? "—")}`;
              return (
                <li key={i}>
                  <strong>{title}</strong>
                  <span className="muted"> — {dim}</span>
                </li>
              );
            })}
          </ul>
        ) : null}
      </div>
    );
  }
  if (s.includes("wardrobe") || s.includes("panels")) {
    return (
      <div className="bid-estimate-summary">
        <p className="bid-estimate-line">
          <strong>Flow:</strong> {String(ep.flowLabel ?? "—")}
        </p>
        <p className="bid-estimate-line">
          <strong>Dimensions:</strong> {String(ep.lengthText ?? "—")} × {String(ep.heightText ?? "—")}
        </p>
        <p className="bid-estimate-line">
          <strong>Panels:</strong> {ep.panelCount != null ? String(ep.panelCount) : "—"}
        </p>
      </div>
    );
  }
  return (
    <p className="muted small">
      Scope <strong>{s || "—"}</strong> — see full selections below.
    </p>
  );
}

/**
 * Loads per-window preview URLs from `preview_image_url` on each row, or Firestore `products/{inspiration_product_id}`.
 */
function useWindowEstimatePreviewRows(scope, raw) {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    const s = String(scope ?? "").trim();
    const ep = raw?.estimatePayload;
    if (s !== "windows" || !ep || typeof ep !== "object") {
      setRows([]);
      setLoading(false);
      return;
    }
    const names = Array.isArray(ep.windowNames) ? ep.windowNames : [];
    const we = Array.isArray(ep.windowEstimates) ? ep.windowEstimates : [];
    const n = Math.max(names.length, we.length);
    if (n === 0) {
      setRows([]);
      setLoading(false);
      return;
    }

    let cancelled = false;
    setLoading(true);

    (async () => {
      const out = [];
      for (let i = 0; i < n; i++) {
        const w = we[i] ?? {};
        const title = names[i]?.trim() || `Window ${i + 1}`;
        let url = "";
        for (const key of ["preview_image_url", "previewImageUrl"]) {
          const v = w?.[key];
          if (typeof v === "string" && v.trim()) {
            url = v.trim();
            break;
          }
        }
        if (!url) {
          const pid = String(w.inspiration_product_id ?? "").trim();
          if (pid) {
            try {
              url = await getInspirationProductPreviewUrl(pid);
            } catch {
              url = "";
            }
          }
        }
        if (!cancelled) {
          out.push({ key: `${i}-${title}`, title, url: url || "" });
        }
      }
      if (!cancelled) {
        setRows(out);
        setLoading(false);
      }
    })();

    return () => {
      cancelled = true;
    };
  }, [scope, raw]);

  return { rows, loading };
}

function BidWindowProductPreviews({ rows, loading }) {
  if (!rows.length && !loading) return null;
  return (
    <div className="bid-window-previews">
      <p className="muted small bid-window-previews-heading">Selected product (per window)</p>
      {loading ? (
        <p className="muted small">Loading product images…</p>
      ) : (
        <div className="bid-window-previews-grid">
          {rows.map((r) => (
            <div key={r.key} className="bid-window-preview-card">
              <div className="bid-window-preview-image-wrap">
                {r.url ? (
                  <img src={r.url} alt="" className="bid-window-preview-img" loading="lazy" />
                ) : (
                  <div className="bid-window-preview-placeholder muted small">No image on file</div>
                )}
              </div>
              <p className="bid-window-preview-title">{r.title}</p>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

function BidsPage() {
  const [projects, setProjects] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [search, setSearch] = useState("");
  const [detailProject, setDetailProject] = useState(null);
  const [responses, setResponses] = useState([]);
  const [loadingResponses, setLoadingResponses] = useState(false);
  const [detailMessage, setDetailMessage] = useState("");

  const [bidProject, setBidProject] = useState(null);
  const [bidQuote, setBidQuote] = useState("");
  const [bidProposal, setBidProposal] = useState("");
  const [bidSubmitting, setBidSubmitting] = useState(false);
  const [bidError, setBidError] = useState("");
  const [bidFabricators, setBidFabricators] = useState([]);
  const [bidFabricatorsLoading, setBidFabricatorsLoading] = useState(false);
  const [bidFabricatorId, setBidFabricatorId] = useState("");

  const bidPreviewScope = bidProject ? String(bidProject.raw?.scope ?? "").trim() || "—" : "";
  const bidPreviewRaw = bidProject?.raw ?? null;
  const detailPreviewScope = detailProject ? String(detailProject.raw?.scope ?? "").trim() || "—" : "";
  const detailPreviewRaw = detailProject?.raw ?? null;
  const bidWindowPreviews = useWindowEstimatePreviewRows(bidPreviewScope, bidPreviewRaw);
  const detailWindowPreviews = useWindowEstimatePreviewRows(detailPreviewScope, detailPreviewRaw);

  async function loadProjects() {
    try {
      setLoading(true);
      setError("");
      const result = await getBidProjects(200);
      setProjects(result);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load bid projects");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadProjects();
  }, []);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return projects;
    return projects.filter((p) => {
      const hay = [
        p.id,
        p.projectTitle,
        p.homeownerName,
        p.homeownerPhone,
        p.status,
        p.acceptedProposal,
      ]
        .filter(Boolean)
        .join(" ")
        .toLowerCase();
      return hay.includes(q);
    });
  }, [projects, search]);

  async function openDetails(project) {
    setDetailProject(project);
    setDetailMessage("");
    setResponses([]);
    setLoadingResponses(true);
    try {
      const list = await getBidProjectResponses(project.id, 200);
      setResponses(list);
    } catch (err) {
      const embedded = Array.isArray(project.embeddedResponses) ? project.embeddedResponses : [];
      if (embedded.length) {
        setResponses(embedded.map((r, idx) => ({ id: r?.id ?? `embedded_${idx}`, ...(r ?? {}) })));
      } else {
        setDetailMessage(err instanceof Error ? err.message : "Failed to load responses.");
      }
    } finally {
      setLoadingResponses(false);
    }
  }

  function openBidModal(project, e) {
    e?.stopPropagation?.();
    setBidProject(project);
    setBidQuote("");
    setBidProposal("");
    setBidError("");
    setBidFabricatorId("");
    setBidFabricatorsLoading(true);
    listFabricators(500)
      .then(setBidFabricators)
      .catch(() => setBidFabricators([]))
      .finally(() => setBidFabricatorsLoading(false));
  }

  function closeBidModal() {
    setBidProject(null);
    setBidSubmitting(false);
    setBidError("");
    setBidFabricators([]);
    setBidFabricatorId("");
  }

  const sortedBidFabricators = useMemo(() => {
    return [...bidFabricators].sort((a, b) =>
      String(a.businessName || a.id).localeCompare(String(b.businessName || b.id), undefined, {
        sensitivity: "base",
      }),
    );
  }, [bidFabricators]);

  async function onSubmitBid(e) {
    e.preventDefault();
    if (!bidProject) return;
    if (!bidFabricatorId) {
      setBidError("Select a fabricator from the directory.");
      return;
    }
    const fab = sortedBidFabricators.find((f) => f.id === bidFabricatorId);
    if (!fab) {
      setBidError("Selected fabricator is not available. Close and open this dialog again.");
      return;
    }
    const vendorName =
      String(fab.businessName || fab.companyPersonName || "").trim() || "Fabricator";
    setBidSubmitting(true);
    setBidError("");
    try {
      const wasDetailOpen = detailProject?.id === bidProject.id;
      await submitBidProjectResponse(bidProject.id, {
        quotationAmount: bidQuote,
        proposalText: bidProposal,
        customerBudget: bidProject.estimatedAmount ?? 0,
        vendorId: fab.id,
        vendorName,
      });
      closeBidModal();
      await loadProjects();
      if (wasDetailOpen) {
        try {
          const list = await getBidProjectResponses(bidProject.id, 200);
          setResponses(list);
        } catch {
          // ignore
        }
      }
      setMessage("Bid submitted.");
      setTimeout(() => setMessage(""), 4000);
    } catch (err) {
      setBidError(err instanceof Error ? err.message : "Failed to submit bid.");
    } finally {
      setBidSubmitting(false);
    }
  }

  const rawDetail = detailProject?.raw ?? {};
  const scopeLabel = String(rawDetail.scope ?? "").trim() || "—";

  const rawBidModal = bidProject?.raw ?? {};
  const scopeBidModal = bidProject ? String(rawBidModal.scope ?? "").trim() || "—" : "—";
  const homeownerUidBid = String(bidProject?.homeownerId ?? rawBidModal.homeownerId ?? "").trim();

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Bid Eye</h2>
          <p className="muted">Live homeowner bid projects and fabricator responses.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={loadProjects}>
          Refresh
        </button>
      </header>

      <section className="card">
        <div className="admin-page-toolbar">
          <label className="ig-field">
            <span className="ig-field-label">Search</span>
            <input
              className="ig-input"
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search by project, homeowner, phone, or status"
            />
          </label>
          <p className="muted small admin-toolbar-stat">
            Total: {projects.length} · Showing: {filtered.length}
          </p>
        </div>

        {message ? <p className="admin-flash-success">{message}</p> : null}
        {loading ? <p className="muted">Loading bid projects...</p> : null}
        {!loading && error ? <p className="error">{error}</p> : null}

        {!loading && !error && filtered.length === 0 ? <p className="muted">No bid projects found.</p> : null}

        {!loading && !error && filtered.length > 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Project</th>
                  <th>Homeowner</th>
                  <th>Budget</th>
                  <th>Accepted</th>
                  <th>Status</th>
                  <th>Created</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map((p) => (
                  <tr key={p.id}>
                    <td>
                      <strong>{p.projectTitle || "—"}</strong>
                      <div className="muted small mono admin-table-cell-uid admin-subline-id" title={p.id}>
                        {p.id}
                      </div>
                    </td>
                    <td>
                      <div>{p.homeownerName || "—"}</div>
                      <div className="muted small">{p.homeownerPhone || "—"}</div>
                    </td>
                    <td className="admin-tabular-nums admin-table-nowrap">PKR {formatPkr(p.estimatedAmount)}</td>
                    <td className="admin-tabular-nums admin-table-nowrap">PKR {formatPkr(p.acceptedAmount)}</td>
                    <td>{p.status || "Live"}</td>
                    <td className="admin-table-nowrap">{formatDate(p.createdAt)}</td>
                    <td className="admin-table-actions">
                      <button type="button" className="btn btn-outline" onClick={() => openDetails(p)}>
                        View
                      </button>
                      <button type="button" className="btn btn-accent" onClick={(e) => openBidModal(p, e)}>
                        Bid Now
                      </button>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>

      {detailProject ? (
        <div
          className="ig-modal-backdrop"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setDetailProject(null);
          }}
        >
          <div className="ig-modal card ig-modal-bid-eye" role="dialog" aria-labelledby="bid-eye-title">
            <div className="ig-modal-head">
              <h3 id="bid-eye-title">Proposals & Bids · {detailProject.projectTitle}</h3>
              <button type="button" className="btn btn-ghost" onClick={() => setDetailProject(null)}>
                Close
              </button>
            </div>

            <div className="bid-eye-modal-body">
              <div className="bid-eye-grid-top">
                <div className="dark-card" style={{ padding: 12 }}>
                  <p className="muted small" style={{ marginTop: 0 }}>
                    Homeowner
                  </p>
                  <p style={{ margin: 0 }}>
                    <strong>{detailProject.homeownerName || "—"}</strong>
                  </p>
                  <p className="muted small" style={{ margin: "6px 0 0" }}>
                    {detailProject.homeownerPhone || "—"}
                  </p>
                  <p className="muted small" style={{ margin: "8px 0 0" }}>
                    UID:{" "}
                    <span className="mono" title={rawDetail.homeownerId}>
                      {rawDetail.homeownerId || "—"}
                    </span>
                  </p>
                </div>
                <div className="dark-card" style={{ padding: 12 }}>
                  <p className="muted small" style={{ marginTop: 0 }}>
                    Project meta
                  </p>
                  <p style={{ margin: 0 }}>
                    <strong>Scope:</strong> {scopeLabel}
                  </p>
                  <p style={{ margin: "6px 0 0" }} className="muted small">
                    Design ID: <span className="mono">{String(rawDetail.designId ?? "—")}</span>
                  </p>
                  <p style={{ margin: "6px 0 0" }} className="muted small">
                    Listing ID: <span className="mono">{detailProject.id}</span>
                  </p>
                  <p style={{ margin: "6px 0 0" }} className="muted small">
                    Source: {String(rawDetail.source ?? "—")}
                  </p>
                  <p style={{ margin: "6px 0 0" }} className="muted small">
                    Expires: {formatDate(rawDetail.expiresAt)}
                  </p>
                </div>
              </div>

              <div className="dark-card" style={{ padding: 12 }}>
                <p className="muted small" style={{ marginTop: 0 }}>
                  Budget (app)
                </p>
                <p style={{ margin: 0, fontSize: "1.25rem", fontWeight: 700 }}>
                  PKR {formatPkr(detailProject.estimatedAmount)}
                </p>
                <p style={{ margin: "8px 0 0" }} className="muted small">
                  Accepted: <strong>PKR {formatPkr(detailProject.acceptedAmount)}</strong>
                </p>
                {rawDetail.acceptedVendorName || rawDetail.acceptedCompanyName ? (
                  <p style={{ margin: "6px 0 0" }} className="small">
                    Accepted vendor: {String(rawDetail.acceptedVendorName ?? rawDetail.acceptedCompanyName ?? "—")}
                  </p>
                ) : null}
              </div>

              <div className="dark-card" style={{ padding: 12 }}>
                <p className="muted small" style={{ marginTop: 0 }}>
                  Estimate details
                </p>
                <EstimateScopeSummary scope={rawDetail.scope} raw={rawDetail} />
                <BidWindowProductPreviews rows={detailWindowPreviews.rows} loading={detailWindowPreviews.loading} />
              </div>

              <div className="dark-card" style={{ padding: 12 }}>
                <p className="muted small" style={{ marginTop: 0 }}>
                  Accepted proposal
                </p>
                <p style={{ margin: 0 }}>{detailProject.acceptedProposal || "—"}</p>
              </div>

              <div className="bid-readable-block bid-readable-static">
                <p className="bid-readable-static-title">Estimate (plain text)</p>
                <pre className="bid-readable-pre">
                  {estimatePayloadToReadableText(scopeLabel, rawDetail.estimatePayload)}
                </pre>
              </div>

              <div style={{ marginTop: 14 }}>
                <h4 style={{ margin: "0 0 8px" }}>Fabricator responses</h4>
                {detailMessage ? <p className="error">{detailMessage}</p> : null}
                {loadingResponses ? <p className="muted">Loading responses...</p> : null}

                {!loadingResponses && !responses.length ? (
                  <p className="muted">No fabricator bids yet.</p>
                ) : null}

                {!loadingResponses && responses.length ? (
                  <div className="stack">
                    {responses.map((r) => {
                      const vendorName = firstString(r, ["vendorName", "fabricatorName", "name"], "—");
                      const vendorId = firstString(r, ["vendorId", "fabricatorId"], "");
                      const amount = r.quotationAmount ?? r.amount ?? r.quotation ?? null;
                      const status = firstString(r, ["status"], "—");
                      const text = firstString(r, ["proposalText", "proposal", "message", "notes"], "");
                      const diff = r.differenceValue ?? r.difference ?? null;
                      return (
                        <div key={r.id} className="item">
                          <div className="item-head">
                            <p style={{ margin: 0, fontWeight: 700 }}>
                              {vendorName}{" "}
                              {vendorId ? <span className="muted small mono">({vendorId})</span> : null}
                            </p>
                            <span className="muted small">{status}</span>
                          </div>
                          <p className="muted small" style={{ marginTop: 6 }}>
                            Quotation: <strong>PKR {formatPkr(amount)}</strong>
                            {diff != null && Number.isFinite(Number(diff)) ? (
                              <span> · Δ PKR {formatPkr(diff)}</span>
                            ) : null}
                          </p>
                          <p className="muted small" style={{ marginTop: 4 }}>
                            Submitted: {formatDate(r.createdAt)}
                          </p>
                          {text ? <p style={{ marginTop: 6, marginBottom: 0 }}>{text}</p> : null}
                        </div>
                      );
                    })}
                  </div>
                ) : null}
              </div>

              <div className="ig-modal-actions" style={{ marginTop: 16 }}>
                <button type="button" className="btn btn-outline" onClick={() => setDetailProject(null)}>
                  Close
                </button>
                <button
                  type="button"
                  className="btn btn-accent"
                  onClick={() => {
                    const p = detailProject;
                    setDetailProject(null);
                    openBidModal(p);
                  }}
                >
                  Bid Now
                </button>
              </div>
            </div>
          </div>
        </div>
      ) : null}

      {bidProject ? (
        <div
          className="ig-modal-backdrop"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) closeBidModal();
          }}
        >
          <div className="ig-modal card ig-modal-bid-submit" role="dialog" aria-labelledby="bid-now-title">
            <div className="ig-modal-head">
              <h3 id="bid-now-title">Submit bid</h3>
              <button type="button" className="btn btn-ghost" onClick={closeBidModal}>
                Close
              </button>
            </div>
            <form className="bid-submit-modal-form" onSubmit={onSubmitBid}>
              <div className="bid-submit-modal-body">
                <div className="bid-submit-summary">
                  <p>
                    Project: <strong>{bidProject.projectTitle || "—"}</strong>
                  </p>
                  <p>
                    Customer budget: <strong>PKR {formatPkr(bidProject.estimatedAmount)}</strong>
                  </p>
                </div>

                <div className="bid-submit-details-card">
                  <h4>Project & customer</h4>
                  <p className="muted small" style={{ margin: "0 0 0.65rem" }}>
                    <strong style={{ color: "var(--admin-text)" }}>{bidProject.homeownerName || "—"}</strong>
                    <span> · {bidProject.homeownerPhone || "—"}</span>
                  </p>
                  <div className="bid-submit-meta-grid">
                    <div>
                      <span className="muted">Scope</span>
                      {scopeBidModal}
                    </div>
                    <div>
                      <span className="muted">Design ID</span>
                      <span className="mono small">{String(rawBidModal.designId ?? "—")}</span>
                    </div>
                    <div>
                      <span className="muted">Listing ID</span>
                      <span className="mono small">{bidProject.id}</span>
                    </div>
                    <div>
                      <span className="muted">Source</span>
                      {String(rawBidModal.source ?? "—")}
                    </div>
                    <div>
                      <span className="muted">Homeowner UID</span>
                      <span className="mono small" title={homeownerUidBid}>
                        {homeownerUidBid || "—"}
                      </span>
                    </div>
                    <div>
                      <span className="muted">Expires</span>
                      {formatDate(rawBidModal.expiresAt)}
                    </div>
                  </div>
                  <p className="muted small" style={{ margin: "0 0 0.5rem", fontWeight: 600 }}>
                    Estimate summary
                  </p>
                  <EstimateScopeSummary scope={rawBidModal.scope} raw={rawBidModal} />
                  <BidWindowProductPreviews rows={bidWindowPreviews.rows} loading={bidWindowPreviews.loading} />
                  <label className="bid-submit-field bid-submit-field--fabricator">
                    <span>Fabricator (directory)</span>
                    <select
                      className="ig-input"
                      required
                      value={bidFabricatorId}
                      disabled={bidFabricatorsLoading}
                      onChange={(e) => setBidFabricatorId(e.target.value)}
                    >
                      <option value="">
                        {bidFabricatorsLoading ? "Loading fabricators…" : "Select a fabricator…"}
                      </option>
                      {sortedBidFabricators.map((f) => {
                        const label = [f.businessName || "—", f.contactPersonMobileNumber, f.businessLocation]
                          .filter(Boolean)
                          .join(" · ");
                        return (
                          <option key={f.id} value={f.id} title={label}>
                            {label.length > 96 ? `${label.slice(0, 93)}…` : label}
                          </option>
                        );
                      })}
                    </select>
                    {!bidFabricatorsLoading && sortedBidFabricators.length === 0 ? (
                      <span className="muted small">No fabricators in the directory. Add them under Fabricator.</span>
                    ) : null}
                  </label>
                  <p className="muted small" style={{ margin: "0.75rem 0 0.35rem", fontWeight: 600 }}>
                    Full selections (plain text)
                  </p>
                  <pre className="bid-submit-readable-pre">
                    {estimatePayloadToReadableText(scopeBidModal, rawBidModal.estimatePayload)}
                  </pre>
                </div>

                <label className="bid-submit-field">
                  <span>Your quotation (PKR)</span>
                  <input
                    className="ig-input"
                    type="number"
                    min={1}
                    step={1}
                    required
                    value={bidQuote}
                    onChange={(e) => setBidQuote(e.target.value)}
                    placeholder="e.g. 92000"
                  />
                </label>
                <label className="bid-submit-field">
                  <span>Proposal</span>
                  <textarea
                    className="ig-input"
                    rows={5}
                    required
                    value={bidProposal}
                    onChange={(e) => setBidProposal(e.target.value)}
                    placeholder="Scope, timeline, warranty, materials…"
                  />
                </label>
                {bidError ? <p className="error">{bidError}</p> : null}
              </div>
              <div className="ig-modal-actions bid-submit-actions">
                <button type="button" className="btn btn-ghost" onClick={closeBidModal}>
                  Cancel
                </button>
                <button
                  type="submit"
                  className="btn btn-accent"
                  disabled={bidSubmitting || bidFabricatorsLoading || sortedBidFabricators.length === 0}
                >
                  {bidSubmitting ? "Submitting…" : "Submit bid"}
                </button>
              </div>
            </form>
          </div>
        </div>
      ) : null}
    </>
  );
}

export default BidsPage;
