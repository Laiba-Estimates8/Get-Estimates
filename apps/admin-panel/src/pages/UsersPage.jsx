import { useEffect, useMemo, useState } from "react";
import { useOutletContext } from "react-router-dom";
import {
  createAdminAccount,
  listAdminAccounts,
  revokeAdminAccount,
} from "../firebase/services";
import { formatDate, toFriendlyError } from "../utils/format";
import CopyIdButton from "../components/CopyIdButton";

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

function UsersPage() {
  const { user } = useOutletContext() ?? {};
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [removingUid, setRemovingUid] = useState("");
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [form, setForm] = useState({
    fullName: "",
    email: "",
    password: "",
    role: "admin",
  });

  const isProjectOwner = user?.uid === PROJECT_OWNER_UID;

  async function loadAdmins() {
    try {
      setLoading(true);
      setError("");
      const list = await listAdminAccounts(500);
      setRows(list);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load admin users."));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadAdmins();
  }, []);

  const adminsCount = useMemo(() => rows.length, [rows]);

  async function onCreateAdmin(e) {
    e.preventDefault();
    if (!isProjectOwner) return;
    try {
      setSaving(true);
      setError("");
      setMessage("");
      await createAdminAccount({
        actorUid: user.uid,
        fullName: form.fullName,
        email: form.email,
        password: form.password,
        role: form.role,
      });
      setMessage("Admin account created successfully.");
      setForm({ fullName: "", email: "", password: "", role: "admin" });
      await loadAdmins();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to create admin account."));
    } finally {
      setSaving(false);
    }
  }

  async function onRemoveAdmin(row) {
    if (!isProjectOwner) return;
    if (!window.confirm(`Remove admin access for ${row.fullName || row.email || row.uid}?`)) return;
    try {
      setRemovingUid(row.uid);
      setError("");
      setMessage("");
      await revokeAdminAccount({ actorUid: user.uid, targetUid: row.uid });
      setMessage("Admin access removed.");
      await loadAdmins();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to remove admin access."));
    } finally {
      setRemovingUid("");
    }
  }

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Users</h2>
          <p className="muted">Admin account management.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={loadAdmins}>
          Refresh
        </button>
      </header>

      <section className="card">
        <div className="admin-meta-lines">
          <p className="muted small">Total admin accounts: {adminsCount}</p>
          {!isProjectOwner ? (
            <p className="muted small">Only the project owner can create or remove admin accounts.</p>
          ) : null}
        </div>
        {message ? <p className="admin-flash-success">{message}</p> : null}
        {error ? <p className="error">{error}</p> : null}

        <form className="admin-form-panel" onSubmit={onCreateAdmin}>
          <div className="admin-form-panel-grid">
            <label className="ig-field">
              <span className="ig-field-label">Full Name</span>
              <input
                className="ig-input"
                value={form.fullName}
                onChange={(e) => setForm((f) => ({ ...f, fullName: e.target.value }))}
                disabled={!isProjectOwner || saving}
                autoComplete="name"
              />
            </label>
            <label className="ig-field">
              <span className="ig-field-label">Email</span>
              <input
                className="ig-input"
                type="email"
                value={form.email}
                onChange={(e) => setForm((f) => ({ ...f, email: e.target.value }))}
                disabled={!isProjectOwner || saving}
                autoComplete="email"
              />
            </label>
            <label className="ig-field">
              <span className="ig-field-label">Password</span>
              <input
                className="ig-input"
                type="password"
                value={form.password}
                onChange={(e) => setForm((f) => ({ ...f, password: e.target.value }))}
                disabled={!isProjectOwner || saving}
                autoComplete="new-password"
              />
            </label>
            <label className="ig-field">
              <span className="ig-field-label">Role</span>
              <select
                className="ig-input"
                value={form.role}
                onChange={(e) => setForm((f) => ({ ...f, role: e.target.value }))}
                disabled={!isProjectOwner || saving}
              >
                <option value="admin">Admin</option>
                <option value="super_admin">Super Admin</option>
                <option value="support">Support</option>
                <option value="social_reporter">Daily reports — submit only</option>
              </select>
            </label>
          </div>
          <div className="admin-form-panel-actions">
            <button type="submit" className="btn btn-accent" disabled={!isProjectOwner || saving}>
              {saving ? "Creating..." : "Create Admin"}
            </button>
          </div>
        </form>

        {loading ? (
          <p className="admin-loading">
            <span className="admin-spinner" aria-hidden="true" />
            Loading admin accounts…
          </p>
        ) : null}
        {!loading && rows.length === 0 ? <p className="muted">No admin accounts found.</p> : null}

        {!loading && rows.length > 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Full Name</th>
                  <th>Email</th>
                  <th>Role</th>
                  <th>Created At</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((row) => (
                  <tr key={row.uid}>
                    <td>{row.fullName || "—"}</td>
                    <td>{row.email || "—"}</td>
                    <td>{row.role || "admin"}</td>
                    <td className="admin-table-nowrap">{formatDate(row.createdAt)}</td>
                    <td className="admin-table-actions">
                      <button
                        type="button"
                        className="btn btn-danger"
                        disabled={!isProjectOwner || row.uid === PROJECT_OWNER_UID || removingUid === row.uid}
                        onClick={() => onRemoveAdmin(row)}
                      >
                        {removingUid === row.uid ? "Removing..." : "Remove Admin"}
                      </button>
                      <CopyIdButton value={row.uid} label="Copy account ID" />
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

export default UsersPage;
