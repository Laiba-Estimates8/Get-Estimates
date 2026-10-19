import { useEffect, useState } from "react";
import {
  getSupportThreads,
  updateSupportThreadStatus,
} from "../firebase/services";
import { formatDate, formatSupportTicketRef, toFriendlyError } from "../utils/format";

const statusOptions = [
  { value: "open", label: "Open" },
  { value: "pending", label: "In progress" },
  { value: "resolved", label: "Resolved" },
  { value: "closed", label: "Closed" },
];

function SupportPage() {
  const [threads, setThreads] = useState([]);
  const [loading, setLoading] = useState(true);
  const [savingId, setSavingId] = useState("");
  const [error, setError] = useState("");

  async function loadThreads() {
    try {
      setLoading(true);
      setError("");
      const result = await getSupportThreads(50);
      setThreads(result);
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load support threads."));
    } finally {
      setLoading(false);
    }
  }

  async function onChangeStatus(threadId, status) {
    try {
      setSavingId(threadId);
      await updateSupportThreadStatus(threadId, status);
      setThreads((current) =>
        current.map((item) =>
          item.id === threadId ? { ...item, status, updatedAt: new Date() } : item,
        ),
      );
    } catch (err) {
      setError(toFriendlyError(err, "Failed to update status."));
    } finally {
      setSavingId("");
    }
  }

  useEffect(() => {
    loadThreads();
  }, []);

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Support Threads</h2>
          <p className="muted">Review and update ticket status.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={loadThreads}>
          Refresh
        </button>
      </header>

      <section className="card">
        {loading ? (
          <p className="admin-loading">
            <span className="admin-spinner" aria-hidden="true" />
            Loading support threads…
          </p>
        ) : null}
        {!loading && error ? <p className="error">{error}</p> : null}
        {!loading && !error && threads.length === 0 ? <p>No support threads found.</p> : null}

        {!loading && !error && threads.length > 0 ? (
          <div className="stack">
            {threads.map((thread) => (
              <article key={thread.id} className="item">
                <div className="item-head">
                  <p>
                    <strong>{thread.subject ?? "Support Request"}</strong>
                  </p>
                  <p className="muted small">
                    {thread.queueLabel ?? "Support"} · {thread.requesterRole ?? "requester"}
                    {thread.requesterId ? ` · ${thread.requesterId}` : ""}
                  </p>
                  <p className="muted small">{formatSupportTicketRef(thread.id)}</p>
                  <p className="muted small">
                    Updated: {formatDate(thread.updatedAt ?? thread.createdAt)}
                  </p>
                </div>
                <p className="support-thread-preview">{thread.preview ?? thread.lastMessage ?? "No preview"}</p>
                <label className="support-status">
                  Status
                  <select
                    value={thread.status ?? "open"}
                    disabled={savingId === thread.id}
                    onChange={(event) => onChangeStatus(thread.id, event.target.value)}
                  >
                    {statusOptions.map(({ value, label }) => (
                      <option key={value} value={value}>
                        {label}
                      </option>
                    ))}
                  </select>
                </label>
              </article>
            ))}
          </div>
        ) : null}
      </section>
    </>
  );
}

export default SupportPage;
