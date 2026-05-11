import { useEffect, useMemo, useState } from "react";
import { createFabricator, listFabricators, seedFabricators } from "../firebase/services";
import { formatDate, toFriendlyError } from "../utils/format";

function FabricatorPage() {
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [seeding, setSeeding] = useState(false);
  const [saving, setSaving] = useState(false);
  const [search, setSearch] = useState("");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [licenseFile, setLicenseFile] = useState(null);
  const [form, setForm] = useState({
    companyName: "",
    companyPersonName: "",
    ntnNumber: "",
    contactPersonName: "",
    contactPersonMobileNumber: "",
    businessLocation: "",
  });

  async function loadRows() {
    try {
      setLoading(true);
      setError("");
      const list = await listFabricators(500);
      setRows(list);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load fabricators."));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadRows();
  }, []);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return rows;
    return rows.filter((r) => {
      const hay = [
        r.businessName,
        r.companyPersonName,
        r.ntnNumber,
        r.contactPersonName,
        r.contactPersonMobileNumber,
        r.businessLocation,
        r.kycStatus,
      ]
        .filter(Boolean)
        .join(" ")
        .toLowerCase();
      return hay.includes(q);
    });
  }, [rows, search]);

  async function onSeed() {
    try {
      setSeeding(true);
      setError("");
      setMessage("");
      const created = await seedFabricators(20);
      setMessage(`Seeded ${created} fabricators.`);
      await loadRows();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to seed fabricators."));
    } finally {
      setSeeding(false);
    }
  }

  async function onCreate(e) {
    e.preventDefault();
    try {
      setSaving(true);
      setError("");
      setMessage("");
      await createFabricator({ ...form, licenseFile });
      setMessage("Fabricator created.");
      setForm({
        companyName: "",
        companyPersonName: "",
        ntnNumber: "",
        contactPersonName: "",
        contactPersonMobileNumber: "",
        businessLocation: "",
      });
      setLicenseFile(null);
      await loadRows();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to create fabricator."));
    } finally {
      setSaving(false);
    }
  }

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Fabricators</h2>
          <p className="muted">Create and manage fabricators in the KYC directory.</p>
        </div>
        <div className="row-inline">
          <button className="btn btn-outline" type="button" onClick={loadRows}>
            Refresh
          </button>
          <button className="btn btn-accent" type="button" onClick={onSeed} disabled={seeding}>
            {seeding ? "Seeding..." : "Seed 20"}
          </button>
        </div>
      </header>

      <section className="card" style={{ marginBottom: 16 }}>
        <h3 className="admin-form-section-title">Create Fabricator</h3>
        <form className="uploader-grid uploader-grid--source-order" onSubmit={onCreate}>
          <label className="uploader-field">
            <span className="uploader-label">Company Name *</span>
            <input
              value={form.companyName}
              onChange={(e) => setForm((f) => ({ ...f, companyName: e.target.value }))}
              placeholder="Enter your company name"
              disabled={saving}
            />
          </label>

          <label className="uploader-field">
            <span className="uploader-label">Company Person Name *</span>
            <input
              value={form.companyPersonName}
              onChange={(e) => setForm((f) => ({ ...f, companyPersonName: e.target.value }))}
              placeholder="Enter your company person name"
              disabled={saving}
            />
          </label>

          <label className="uploader-field">
            <span className="uploader-label">NTN Number *</span>
            <input
              value={form.ntnNumber}
              onChange={(e) => setForm((f) => ({ ...f, ntnNumber: e.target.value }))}
              placeholder="Enter your NTN number"
              disabled={saving}
            />
          </label>

          <label className="uploader-field">
            <span className="uploader-label">Contact Person Name *</span>
            <input
              value={form.contactPersonName}
              onChange={(e) => setForm((f) => ({ ...f, contactPersonName: e.target.value }))}
              placeholder="Enter contact person name"
              disabled={saving}
            />
          </label>

          <label className="uploader-field">
            <span className="uploader-label">Contact Person Mobile Number *</span>
            <input
              value={form.contactPersonMobileNumber}
              onChange={(e) => setForm((f) => ({ ...f, contactPersonMobileNumber: e.target.value }))}
              placeholder="+92 300 1234567"
              disabled={saving}
            />
          </label>

          <label className="uploader-field">
            <span className="uploader-label">Business Location *</span>
            <input
              value={form.businessLocation}
              onChange={(e) => setForm((f) => ({ ...f, businessLocation: e.target.value }))}
              placeholder="Enter your business location"
              disabled={saving}
            />
          </label>

          <label className="uploader-field uploader-span-2">
            <span className="uploader-label">Upload Company License * (PDF, JPG, PNG — Max 5MB)</span>
            <input
              type="file"
              accept="application/pdf,image/png,image/jpeg"
              onChange={(e) => setLicenseFile(e.target.files?.[0] ?? null)}
              disabled={saving}
            />
          </label>

          <div className="uploader-span-2 row-inline" style={{ justifyContent: "flex-end", gap: 10 }}>
            <button className="btn btn-accent" type="submit" disabled={saving}>
              {saving ? "Creating..." : "Create Fabricator"}
            </button>
          </div>
        </form>

        {message ? <p className="admin-flash-success">{message}</p> : null}
        {error ? <p className="error">{error}</p> : null}
      </section>

      <section className="card">
        <div className="admin-page-toolbar">
          <label className="ig-field">
            <span className="ig-field-label">Search</span>
            <input
              className="ig-input"
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search by name, phone, NTN, or location"
            />
          </label>
          <p className="muted small admin-toolbar-stat">
            Total: {rows.length} · Showing: {filtered.length}
          </p>
        </div>

        {loading ? (
          <p className="admin-loading">
            <span className="admin-spinner" aria-hidden="true" />
            Loading fabricators…
          </p>
        ) : null}
        {!loading && filtered.length === 0 ? <p className="muted">No fabricators found.</p> : null}

        {!loading && filtered.length > 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Company</th>
                  <th>Contact</th>
                  <th>NTN</th>
                  <th>Location</th>
                  <th>KYC</th>
                  <th>Created</th>
                  <th>License</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map((r) => (
                  <tr key={r.id}>
                    <td>
                      <strong>{r.businessName || "—"}</strong>
                      <div className="muted small">{r.companyPersonName || "—"}</div>
                    </td>
                    <td>
                      <div>{r.contactPersonName || "—"}</div>
                      <div className="muted small">{r.contactPersonMobileNumber || "—"}</div>
                    </td>
                    <td className="admin-tabular-nums">{r.ntnNumber || "—"}</td>
                    <td>{r.businessLocation || "—"}</td>
                    <td>{r.kycStatus || "Pending"}</td>
                    <td>{formatDate(r.createdAt)}</td>
                    <td>
                      {r.licenseUrl ? (
                        <a className="link" href={r.licenseUrl} target="_blank" rel="noreferrer">
                          View
                        </a>
                      ) : (
                        <span className="muted">—</span>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>
    </>
  );
}

export default FabricatorPage;
