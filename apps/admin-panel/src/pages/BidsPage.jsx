import { useEffect, useMemo, useState } from "react";
import { getBidProjectResponses, getBidProjects } from "../firebase/services";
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

function BidsPage() {
  const [projects, setProjects] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [search, setSearch] = useState("");
  const [selected, setSelected] = useState(null);
  const [responses, setResponses] = useState([]);
  const [loadingResponses, setLoadingResponses] = useState(false);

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
    setSelected(project);
    setMessage("");
    setResponses([]);
    setLoadingResponses(true);
    try {
      const list = await getBidProjectResponses(project.id, 200);
      setResponses(list);
    } catch (err) {
      // fallback to embedded responses if subcollection isn't available
      const embedded = Array.isArray(project.embeddedResponses) ? project.embeddedResponses : [];
      if (embedded.length) {
        setResponses(embedded.map((r, idx) => ({ id: r?.id ?? `embedded_${idx}`, ...(r ?? {}) })));
      } else {
        setMessage(err instanceof Error ? err.message : "Failed to load responses.");
      }
    } finally {
      setLoadingResponses(false);
    }
  }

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
                  <th>App Estimate</th>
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
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>

      {selected ? (
        <div
          className="ig-modal-backdrop"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) setSelected(null);
          }}
        >
          <div className="ig-modal card" role="dialog" aria-labelledby="bid-eye-title">
            <div className="ig-modal-head">
              <h3 id="bid-eye-title">Bid Eye • {selected.projectTitle}</h3>
              <button type="button" className="btn btn-ghost" onClick={() => setSelected(null)}>
                Close
              </button>
            </div>

            <div className="grid" style={{ gridTemplateColumns: "1fr 1fr", gap: 12 }}>
              <div className="dark-card" style={{ padding: 12 }}>
                <p className="muted small" style={{ marginTop: 0 }}>
                  Homeowner
                </p>
                <p style={{ margin: 0 }}>
                  <strong>{selected.homeownerName || "—"}</strong>
                </p>
                <p className="muted small" style={{ margin: "6px 0 0" }}>
                  {selected.homeownerPhone || "—"}
                </p>
              </div>
              <div className="dark-card" style={{ padding: 12 }}>
                <p className="muted small" style={{ marginTop: 0 }}>
                  Amounts
                </p>
                <p style={{ margin: 0 }}>App estimate: <strong>PKR {formatPkr(selected.estimatedAmount)}</strong></p>
                <p style={{ margin: "6px 0 0" }}>Accepted: <strong>PKR {formatPkr(selected.acceptedAmount)}</strong></p>
              </div>
            </div>

            <div className="dark-card" style={{ marginTop: 12 }}>
              <p className="muted small" style={{ marginTop: 0 }}>
                Accepted proposal
              </p>
              <p style={{ margin: 0 }}>{selected.acceptedProposal || "Pending homeowner decision"}</p>
            </div>

            <div style={{ marginTop: 14 }}>
              <h4 style={{ margin: "0 0 8px" }}>Fabricator Responses</h4>
              {loadingResponses ? <p className="muted">Loading responses...</p> : null}
              {message ? <p className="error">{message}</p> : null}

              {!loadingResponses && !responses.length ? (
                <p className="muted">No fabricator responses yet.</p>
              ) : null}

              {!loadingResponses && responses.length ? (
                <div className="stack">
                  {responses.map((r) => {
                    const vendorName = firstString(r, ["vendorName", "fabricatorName", "name"], "—");
                    const vendorId = firstString(r, ["vendorId", "fabricatorId"], "");
                    const amount = r.quotationAmount ?? r.amount ?? r.quotation ?? null;
                    const status = firstString(r, ["status"], "—");
                    const text = firstString(r, ["proposalText", "proposal", "message", "notes"], "");
                    return (
                      <div key={r.id} className="item">
                        <div className="item-head">
                          <p style={{ margin: 0, fontWeight: 700 }}>
                            {vendorName} {vendorId ? <span className="muted small mono">({vendorId})</span> : null}
                          </p>
                          <span className="muted small">{status}</span>
                        </div>
                        <p className="muted small" style={{ marginTop: 6 }}>
                          Quotation: <strong>PKR {formatPkr(amount)}</strong>
                        </p>
                        {text ? <p style={{ marginTop: 6, marginBottom: 0 }}>{text}</p> : null}
                      </div>
                    );
                  })}
                </div>
              ) : null}
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}

export default BidsPage;
