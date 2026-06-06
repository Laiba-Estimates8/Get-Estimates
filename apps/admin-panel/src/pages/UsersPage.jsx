import { useEffect, useMemo, useState } from "react";
import { useOutletContext } from "react-router-dom";
import {
  createAdminAccount,
  findUserByEmail,
  listAdminAccounts,
  revokeAdminAccount,
  updateAdminUserRole,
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
  const [searchEmail, setSearchEmail] = useState("");
  const [searchingUser, setSearchingUser] = useState(false);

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

  async function onSearchUser(e) {
    e.preventDefault();
    if (!isProjectOwner) {
      setError("Only the project owner can search and restore users.");
      return;
    }
    const emailToSearch = searchEmail.trim().toLowerCase();
    if (!emailToSearch) return;

    try {
      setSearchingUser(true);
      setError("");
      setMessage("");
      const foundUser = await findUserByEmail(emailToSearch);
      if (!foundUser) {
        setError(`No user found with email: ${emailToSearch}`);
        return;
      }

      const alreadyInList = rows.some((r) => r.uid === foundUser.uid);
      if (alreadyInList) {
        setMessage(`User ${emailToSearch} is already in the list.`);
        return;
      }

      const formattedUser = {
        id: foundUser.id,
        uid: foundUser.uid,
        fullName: foundUser.fullName,
        email: foundUser.email,
        phoneNumber: foundUser.phoneNumber,
        role: foundUser.role || "admin",
        isAdmin: true,
        createdAt: foundUser.createdAt,
      };

      setRows((prev) => [formattedUser, ...prev]);
      setSearchEmail("");
      setMessage(`User ${emailToSearch} found and added to the table below.`);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to search user."));
    } finally {
      setSearchingUser(false);
    }
  }

  async function onUpdateRole(targetUid, newRole) {
    if (!isProjectOwner) {
      setError("Only the project owner can update user roles.");
      return;
    }
    try {
      setSaving(true);
      setError("");
      setMessage("");
      await updateAdminUserRole({
        actorUid: user.uid,
        targetUid,
        newRole,
      });
      setMessage("User role updated successfully.");
      await loadAdmins();
    } catch (err) {
      setError(toFriendlyError(err, "Failed to update user role."));
    } finally {
      setSaving(false);
    }
  }

  async function onCreateAdmin(e) {
    e.preventDefault();
    if (!isProjectOwner) {
      setError("Only the project owner can create admin accounts.");
      return;
    }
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
      setMessage("User created successfully. Reloading list...");
      setForm({ fullName: "", email: "", password: "", role: "admin" });
      setTimeout(() => {
        loadAdmins().then(() => {
          setMessage("User created successfully!");
        });
      }, 500);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to create user account."));
    } finally {
      setSaving(false);
    }
  }

  async function onRemoveAdmin(row) {
    if (!isProjectOwner) {
      setError("Only the project owner can remove admin accounts.");
      return;
    }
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

        {isProjectOwner ? (
          <form className="admin-form-panel" onSubmit={onSearchUser} style={{ marginBottom: "2rem", borderBottom: "1px solid var(--admin-border)", paddingBottom: "1.5rem" }}>
            <h3 style={{ fontSize: "1.1rem", marginBottom: "0.5rem" }}>Search & Restore User Access</h3>
            <p className="muted small" style={{ marginBottom: "1rem" }}>Search for any user by email to view/restore their admin panel access.</p>
            <div className="admin-form-panel-grid" style={{ gridTemplateColumns: "1fr auto", alignItems: "end", gap: "1rem" }}>
              <label className="ig-field" style={{ marginBottom: 0 }}>
                <span className="ig-field-label">Email Address</span>
                <input
                  className="ig-input"
                  type="email"
                  placeholder="e.g. user@getestimates.pk"
                  value={searchEmail}
                  onChange={(e) => setSearchEmail(e.target.value)}
                  disabled={searchingUser}
                  required
                />
              </label>
              <button type="submit" className="btn btn-accent" disabled={searchingUser} style={{ height: "42px" }}>
                {searchingUser ? "Searching..." : "Search User"}
              </button>
            </div>
          </form>
        ) : null}

        <form className="admin-form-panel" onSubmit={onCreateAdmin}>
          <div className="admin-form-panel-grid">
            <label className="ig-field">
              <span className="ig-field-label">Full Name</span>
              <input
                className="ig-input"
                value={form.fullName}
                onChange={(e) => setForm((f) => ({ ...f, fullName: e.target.value }))}
                disabled={saving}
                autoComplete="name"
                required
              />
            </label>
            <label className="ig-field">
              <span className="ig-field-label">Email</span>
              <input
                className="ig-input"
                type="email"
                value={form.email}
                onChange={(e) => setForm((f) => ({ ...f, email: e.target.value }))}
                disabled={saving}
                autoComplete="email"
                required
              />
            </label>
            <label className="ig-field">
              <span className="ig-field-label">Password</span>
              <input
                className="ig-input"
                type="password"
                value={form.password}
                onChange={(e) => setForm((f) => ({ ...f, password: e.target.value }))}
                disabled={saving}
                autoComplete="new-password"
                required
              />
            </label>
            <label className="ig-field">
              <span className="ig-field-label">Role</span>
              <select
                className="ig-input"
                value={form.role}
                onChange={(e) => setForm((f) => ({ ...f, role: e.target.value }))}
                disabled={saving}
              >
                <option value="admin">Admin</option>
                <option value="super_admin">Super Admin</option>
                <option value="superadmin">Super Admin (no underscore)</option>
                <option value="support">Support</option>
                <option value="social_reporter">Daily reports — submit only</option>
                <option value="mag">Marketing, Analytics & Growth (MAG)</option>
              </select>
            </label>
          </div>
          <div className="admin-form-panel-actions">
            <button type="submit" className="btn btn-accent" disabled={saving}>
              {saving ? "Creating..." : "Create User"}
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
                    <td>
                      {!isProjectOwner || row.uid === PROJECT_OWNER_UID ? (
                        <span className="capitalize">{row.role || "admin"}</span>
                      ) : (
                        <select
                          className="ig-input py-1 px-2 text-xs"
                          value={row.role || "admin"}
                          onChange={(e) => onUpdateRole(row.uid, e.target.value)}
                          disabled={saving || removingUid === row.uid}
                          style={{ maxWidth: '180px' }}
                        >
                          <option value="admin">Admin</option>
                          <option value="super_admin">Super Admin</option>
                          <option value="superadmin">Super Admin (no underscore)</option>
                          <option value="support">Support</option>
                          <option value="social_reporter">Daily reports — submit only</option>
                          <option value="mag">Marketing, Analytics & Growth (MAG)</option>
                        </select>
                      )}
                    </td>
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
