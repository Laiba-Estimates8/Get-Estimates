import { useEffect, useMemo, useState } from "react";
import {
  getRegisteredUsers,
  queueResetPasswordSmsRequest,
  updateRegisteredUser,
} from "../firebase/services";
import { formatDate } from "../utils/format";

function toInputDateTime(value) {
  if (!value) return "";
  let raw = value;
  if (typeof value === "object" && typeof value.toDate === "function") raw = value.toDate();
  const d = new Date(raw);
  if (Number.isNaN(d.getTime())) return "";
  const pad = (n) => String(n).padStart(2, "0");
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

function RegisteredUsersPage() {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [sendingUid, setSendingUid] = useState("");
  const [savingUid, setSavingUid] = useState("");
  const [search, setSearch] = useState("");
  const [editUser, setEditUser] = useState(null);
  const [editForm, setEditForm] = useState({ fullName: "", phoneNumber: "", signupDate: "" });
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");

  async function loadUsers() {
    try {
      setLoading(true);
      setError("");
      const list = await getRegisteredUsers(500);
      setUsers(list);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load users.");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadUsers();
  }, []);

  const filteredUsers = useMemo(() => {
    const scoped = users.filter((row) => Boolean(row.isHomeownerSignup));
    const q = search.trim().toLowerCase();
    if (!q) return scoped;
    return scoped.filter((row) => {
      const name = String(row.fullName ?? "").toLowerCase();
      const phone = String(row.phoneNumber ?? "").toLowerCase();
      const uid = String(row.uid ?? row.id ?? "").toLowerCase();
      return name.includes(q) || phone.includes(q) || uid.includes(q);
    });
  }, [users, search]);

  const totalRegisteredUsers = useMemo(
    () => users.filter((row) => Boolean(row.isHomeownerSignup)).length,
    [users],
  );

  async function onSendResetSms(row) {
    try {
      setSendingUid(row.uid || row.id);
      setError("");
      setMessage("");
      await queueResetPasswordSmsRequest({
        uid: row.uid || row.id,
        phoneNumber: row.phoneNumber,
      });
      setMessage("Reset password SMS request queued.");
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to queue SMS request.");
    } finally {
      setSendingUid("");
    }
  }

  function openEdit(row) {
    setEditUser(row);
    setEditForm({
      fullName: row.fullName ?? "",
      phoneNumber: row.phoneNumber ?? "",
      signupDate: toInputDateTime(row.createdAt),
    });
    setError("");
    setMessage("");
  }

  function closeEdit() {
    setEditUser(null);
    setEditForm({ fullName: "", phoneNumber: "", signupDate: "" });
  }

  async function onSaveEdit(e) {
    e.preventDefault();
    if (!editUser) return;
    try {
      setSavingUid(editUser.uid || editUser.id);
      setError("");
      setMessage("");
      const createdAt = editForm.signupDate ? new Date(editForm.signupDate) : null;
      await updateRegisteredUser(editUser.id, {
        fullName: editForm.fullName.trim(),
        phoneNumber: editForm.phoneNumber.trim(),
        createdAt: createdAt && !Number.isNaN(createdAt.getTime()) ? createdAt : editUser.createdAt ?? null,
      });
      setMessage("User info updated.");
      closeEdit();
      await loadUsers();
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to update user.");
    } finally {
      setSavingUid("");
    }
  }

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Registered Users</h2>
          <p className="muted">List of signed-up users with reset SMS action.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={loadUsers}>
          Refresh
        </button>
      </header>

      <section className="card">
        <div className="admin-meta-lines">
          <p className="muted small">
            Showing homeowner-app customer accounts only. Admin panel and office suite users are not listed here.
          </p>
          <p className="muted small">
            {`Total homeowner signups: ${totalRegisteredUsers} · Showing: ${filteredUsers.length}`}
          </p>
        </div>

        <div className="admin-page-toolbar">
          <label className="ig-field">
            <span className="ig-field-label">Search</span>
            <input
              className="ig-input"
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search by name, phone, or UID"
            />
          </label>
        </div>

        {message ? <p className="admin-flash-success">{message}</p> : null}
        {error ? <p className="error">{error}</p> : null}
        {loading ? <p className="muted">Loading users...</p> : null}

        {!loading && filteredUsers.length === 0 ? <p className="muted">No users found.</p> : null}

        {!loading && filteredUsers.length > 0 ? (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Full Name</th>
                  <th>Phone Number</th>
                  <th>UID</th>
                  <th>Signup Date</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {filteredUsers.map((row) => {
                  const uid = row.uid || row.id;
                  const isSending = sendingUid === uid;
                  return (
                    <tr key={uid}>
                      <td>{row.fullName || "—"}</td>
                      <td className="admin-tabular-nums">{row.phoneNumber || "—"}</td>
                      <td className="mono admin-table-cell-uid" title={uid}>
                        {uid}
                      </td>
                      <td className="admin-table-nowrap">{formatDate(row.createdAt)}</td>
                      <td className="admin-table-actions">
                        <button
                          type="button"
                          className="btn btn-outline"
                          onClick={() => openEdit(row)}
                          disabled={savingUid === uid}
                        >
                          <span className="admin-edit-glyph admin-edit-glyph--with-label" aria-hidden>
                            ✎
                          </span>
                          Edit
                        </button>
                        <button
                          type="button"
                          className="btn btn-outline"
                          disabled={isSending || !row.phoneNumber}
                          onClick={() => onSendResetSms(row)}
                        >
                          {isSending ? "Sending..." : "Send Reset SMS"}
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>

      {editUser ? (
        <div
          className="ig-modal-backdrop"
          role="presentation"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget) closeEdit();
          }}
        >
          <div className="ig-modal card ig-modal-narrow" role="dialog" aria-labelledby="ru-edit-title">
            <div className="ig-modal-head">
              <h3 id="ru-edit-title">Edit user</h3>
              <button type="button" className="btn btn-ghost" onClick={closeEdit}>
                Close
              </button>
            </div>
            <form className="ig-modal-form" onSubmit={onSaveEdit}>
              <label className="uploader-label">
                UID (read-only)
                <input className="ig-input" value={editUser.uid || editUser.id} readOnly />
              </label>
              <label className="uploader-label">
                Full Name
                <input
                  className="ig-input"
                  value={editForm.fullName}
                  onChange={(e) => setEditForm((f) => ({ ...f, fullName: e.target.value }))}
                />
              </label>
              <label className="uploader-label">
                Phone Number
                <input
                  className="ig-input"
                  value={editForm.phoneNumber}
                  onChange={(e) => setEditForm((f) => ({ ...f, phoneNumber: e.target.value }))}
                />
              </label>
              <label className="uploader-label">
                Signup Date
                <input
                  type="datetime-local"
                  className="ig-input"
                  value={editForm.signupDate}
                  onChange={(e) => setEditForm((f) => ({ ...f, signupDate: e.target.value }))}
                />
              </label>
              <div className="ig-modal-actions">
                <button type="button" className="btn btn-ghost" onClick={closeEdit}>
                  Cancel
                </button>
                <button type="submit" className="btn btn-accent" disabled={savingUid === (editUser.uid || editUser.id)}>
                  {savingUid === (editUser.uid || editUser.id) ? "Saving..." : "Save"}
                </button>
              </div>
            </form>
          </div>
        </div>
      ) : null}
    </>
  );
}

export default RegisteredUsersPage;
