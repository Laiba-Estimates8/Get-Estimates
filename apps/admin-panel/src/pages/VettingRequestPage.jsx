import { useEffect, useMemo, useState } from "react";
import { getVettingRequests } from "../firebase/services";
import { formatDate, toFriendlyError } from "../utils/format";

function toReadableValue(value) {
  if (value == null) return "—";
  if (typeof value === "string" || typeof value === "number" || typeof value === "boolean") {
    return String(value);
  }
  if (Array.isArray(value)) {
    return value.map((item) => toReadableValue(item)).join(", ");
  }
  if (typeof value === "object" && typeof value.toDate === "function") {
    return formatDate(value);
  }
  if (typeof value === "object") {
    return Object.entries(value)
      .map(([k, v]) => `${humanizeKey(k)}: ${toReadableValue(v)}`)
      .join(" · ");
  }
  return String(value);
}

function humanizeKey(key) {
  const s = String(key ?? "").trim();
  if (!s) return "—";
  return s
    .replace(/[_\-]+/g, " ")
    .replace(/([a-z0-9])([A-Z])/g, "$1 $2")
    .replace(/\s+/g, " ")
    .replace(/\b\w/g, (m) => m.toUpperCase());
}

function humanizeStatus(status) {
  const s = String(status ?? "").trim();
  if (!s) return "—";
  return humanizeKey(s);
}

function VettingRequestPage() {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [error, setError] = useState("");

  async function loadRows() {
    try {
      setLoading(true);
      setError("");
      const list = await getVettingRequests(500);
      setRows(list);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load vetting requests."));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadRows();
  }, []);

  const filteredRows = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return rows;
    return rows.filter((row) => {
      const base = [
        row.fullName,
        row.phoneNumber,
        row.uid,
        row.status,
        JSON.stringify(row.selectedData ?? {}),
      ]
        .filter(Boolean)
        .join(" ")
        .toLowerCase();
      return base.includes(q);
    });
  }, [rows, search]);

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Vetting requests</h2>
          <p className="muted">Review homeowner-submitted vetting forms.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={loadRows}>
          Refresh
        </button>
      </header>

      <section className="card">
        <label className="ig-field" style={{ maxWidth: 360 }}>
          <span className="ig-field-label">Search</span>
          <input
            className="ig-input"
            type="search"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by name, phone, or status"
          />
        </label>
        <p className="muted small" style={{ marginTop: 8, marginBottom: 10 }}>
          Total requests: {rows.length} · Showing: {filteredRows.length}
        </p>

        {error ? <p className="error">{error}</p> : null}
        {loading ? (
          <p className="admin-loading">
            <span className="admin-spinner" aria-hidden="true" />
            Loading vetting requests…
          </p>
        ) : null}
        {!loading && filteredRows.length === 0 ? (
          <p className="muted">No vetting requests found.</p>
        ) : null}

        {!loading && filteredRows.length > 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Full Name</th>
                  <th>Phone Number</th>
                  <th>Submitted Data</th>
                  <th>Status</th>
                  <th>Submitted At</th>
                </tr>
              </thead>
              <tbody>
                {filteredRows.map((row) => {
                  const detailEntries = Object.entries(row.selectedData ?? {});
                  return (
                    <tr key={row.id}>
                      <td>{row.fullName || "—"}</td>
                      <td>{row.phoneNumber || "—"}</td>
                      <td style={{ minWidth: 280 }}>
                        {detailEntries.length ? (
                          <details>
                            <summary>
                              {detailEntries.length === 1
                                ? "1 detail"
                                : `${detailEntries.length} details`}
                            </summary>
                            <div style={{ marginTop: 8 }}>
                              {detailEntries.map(([key, value]) => (
                                <p key={key} className="muted small" style={{ margin: "4px 0" }}>
                                  <strong>{humanizeKey(key)}:</strong> {toReadableValue(value)}
                                </p>
                              ))}
                            </div>
                          </details>
                        ) : (
                          <span className="muted">—</span>
                        )}
                      </td>
                      <td>{humanizeStatus(row.status)}</td>
                      <td>{formatDate(row.createdAt)}</td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>
    </>
  );
}

export default VettingRequestPage;
