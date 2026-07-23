import { useEffect, useMemo, useState } from "react";
import { collection, getDocs, limit, orderBy, query } from "firebase/firestore";
import { httpsCallable } from "firebase/functions";
import { getDownloadURL, ref } from "firebase/storage";
import { db, functions, storage } from "../firebase/config";
import { formatDate, toFriendlyError } from "../utils/format";

const reviewPurchaseOrder = httpsCallable(functions, "reviewHomeownerPurchaseOrder");

function asText(value) {
  return String(value ?? "").trim();
}

function formatPkr(value) {
  const amount = Number(value);
  if (!Number.isFinite(amount)) return "—";
  return `PKR ${new Intl.NumberFormat("en-PK", { maximumFractionDigits: 0 }).format(amount)}`;
}

function statusLabel(value) {
  const status = asText(value).toLowerCase();
  if (!status) return "Unknown";
  return status.charAt(0).toUpperCase() + status.slice(1);
}

function HomeownerPurchaseOrdersPage() {
  const [orders, setOrders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [search, setSearch] = useState("");
  const [status, setStatus] = useState("submitted");
  const [proofUrls, setProofUrls] = useState({});
  const [reviewTarget, setReviewTarget] = useState(null);
  const [reviewNote, setReviewNote] = useState("");
  const [reviewing, setReviewing] = useState(false);

  async function loadOrders() {
    try {
      setLoading(true);
      setError("");
      const snapshot = await getDocs(
        query(collection(db, "homeowner_purchase_orders"), orderBy("submittedAt", "desc"), limit(250)),
      );
      setOrders(snapshot.docs.map((document) => ({ id: document.id, ...document.data() })));
    } catch (err) {
      setError(toFriendlyError(err, "Failed to load homeowner payment submissions."));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadOrders();
  }, []);

  const filteredOrders = useMemo(() => {
    const normalizedSearch = search.trim().toLowerCase();
    return orders.filter((order) => {
      if (status !== "all" && asText(order.status).toLowerCase() !== status) return false;
      if (!normalizedSearch) return true;
      const items = Array.isArray(order.items) ? order.items : [];
      const homeowner = order.homeownerSnapshot ?? {};
      return [
        order.id,
        order.ownerUid,
        homeowner.displayName,
        homeowner.phoneNumber,
        homeowner.email,
        ...items.map((item) => item?.title),
      ]
        .filter(Boolean)
        .join(" ")
        .toLowerCase()
        .includes(normalizedSearch);
    });
  }, [orders, search, status]);

  async function openProof(order) {
    try {
      setError("");
      let url = proofUrls[order.id];
      if (!url) {
        url = await getDownloadURL(ref(storage, order.paymentProofImagePath));
        setProofUrls((current) => ({ ...current, [order.id]: url }));
      }
      window.open(url, "_blank", "noopener,noreferrer");
    } catch (err) {
      setError(toFriendlyError(err, "The payment proof could not be opened."));
    }
  }

  async function confirmReview() {
    if (!reviewTarget) return;
    try {
      setReviewing(true);
      setError("");
      const result = await reviewPurchaseOrder({
        orderId: reviewTarget.order.id,
        decision: reviewTarget.decision,
        expectedRevision: Number(reviewTarget.order.revision || 1),
        reviewNote: reviewNote.trim(),
      });
      const nextStatus = asText(result.data?.status) || reviewTarget.decision;
      const nextRevision = Number(result.data?.revision || Number(reviewTarget.order.revision || 1) + 1);
      setOrders((current) =>
        current.map((order) =>
          order.id === reviewTarget.order.id
            ? { ...order, status: nextStatus, revision: nextRevision, reviewNote: reviewNote.trim() }
            : order,
        ),
      );
      setReviewTarget(null);
      setReviewNote("");
    } catch (err) {
      setError(toFriendlyError(err, "The payment decision could not be saved."));
    } finally {
      setReviewing(false);
    }
  }

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Homeowner payments</h2>
          <p className="muted">Verify transfer proofs before purchased Architecture assets are unlocked.</p>
        </div>
        <button className="btn btn-outline" type="button" onClick={loadOrders} disabled={loading}>
          Refresh
        </button>
      </header>

      <section className="card">
        <div className="flex flex-wrap items-end gap-4">
          <label className="ig-field" style={{ minWidth: 280, flex: "1 1 320px" }}>
            <span className="ig-field-label">Search</span>
            <input
              className="ig-input"
              type="search"
              value={search}
              onChange={(event) => setSearch(event.target.value)}
              placeholder="Order, homeowner, phone, or design"
            />
          </label>
          <label className="ig-field" style={{ minWidth: 180 }}>
            <span className="ig-field-label">Status</span>
            <select className="ig-select" value={status} onChange={(event) => setStatus(event.target.value)}>
              <option value="submitted">Submitted</option>
              <option value="approved">Approved</option>
              <option value="rejected">Rejected</option>
              <option value="all">All statuses</option>
            </select>
          </label>
        </div>
        <p className="muted small" style={{ marginTop: 10 }}>
          {filteredOrders.length} of {orders.length} submissions
        </p>
        {error ? <p className="error" role="alert">{error}</p> : null}
        {loading ? (
          <p className="admin-loading">
            <span className="admin-spinner" aria-hidden="true" />
            Loading homeowner payments…
          </p>
        ) : null}
        {!loading && filteredOrders.length === 0 ? (
          <p className="muted">No payment submissions match these filters.</p>
        ) : null}
        {!loading && filteredOrders.length > 0 ? (
          <div className="table-wrap" style={{ marginTop: 12 }}>
            <table>
              <thead>
                <tr>
                  <th>Submitted</th>
                  <th>Homeowner</th>
                  <th>Designs</th>
                  <th>Term</th>
                  <th>Amount</th>
                  <th>Proof</th>
                  <th>Status</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {filteredOrders.map((order) => {
                  const homeowner = order.homeownerSnapshot ?? {};
                  const items = Array.isArray(order.items) ? order.items : [];
                  const isSubmitted = asText(order.status).toLowerCase() === "submitted";
                  return (
                    <tr key={order.id}>
                      <td style={{ minWidth: 150 }}>
                        {formatDate(order.submittedAt)}
                        <div className="muted small" title={order.id}>{order.id.slice(-12)}</div>
                      </td>
                      <td style={{ minWidth: 190 }}>
                        <strong>{asText(homeowner.displayName) || "Homeowner"}</strong>
                        <div className="muted small">{asText(homeowner.phoneNumber) || asText(homeowner.email) || order.ownerUid}</div>
                      </td>
                      <td style={{ minWidth: 220 }}>
                        {items.map((item) => (
                          <div key={item.productId}>{item.title || item.productId} × {item.quantity || 1}</div>
                        ))}
                      </td>
                      <td>Term {order.architectureTermIndex || "—"}</td>
                      <td><strong>{formatPkr(order.totalDuePkr)}</strong></td>
                      <td>
                        <button className="btn btn-outline" type="button" onClick={() => openProof(order)}>
                          Open proof
                        </button>
                      </td>
                      <td><span className={`status ${asText(order.status).toLowerCase()}`}>{statusLabel(order.status)}</span></td>
                      <td style={{ minWidth: 210 }}>
                        {isSubmitted ? (
                          <div className="flex gap-2">
                            <button
                              className="btn btn-primary"
                              type="button"
                              onClick={() => setReviewTarget({ order, decision: "approved" })}
                            >
                              Approve
                            </button>
                            <button
                              className="btn btn-danger"
                              type="button"
                              onClick={() => setReviewTarget({ order, decision: "rejected" })}
                            >
                              Reject
                            </button>
                          </div>
                        ) : (
                          <span className="muted small">Reviewed</span>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
        ) : null}
      </section>

      {reviewTarget ? (
        <div className="fixed inset-0 z-[100] flex items-center justify-center bg-slate-950/60 p-4" role="presentation">
          <section className="card w-full max-w-lg" role="dialog" aria-modal="true" aria-labelledby="payment-review-title">
            <h3 id="payment-review-title">
              {reviewTarget.decision === "approved" ? "Approve payment?" : "Reject payment proof?"}
            </h3>
            <p className="muted" style={{ marginTop: 8 }}>
              {reviewTarget.decision === "approved"
                ? "Approval immediately unlocks the paid Architecture term for this homeowner."
                : "The homeowner will be notified that the proof needs attention."}
            </p>
            <label className="ig-field" style={{ marginTop: 18 }}>
              <span className="ig-field-label">Review note {reviewTarget.decision === "rejected" ? "(recommended)" : "(optional)"}</span>
              <textarea
                className="ig-input"
                rows={4}
                maxLength={1000}
                value={reviewNote}
                onChange={(event) => setReviewNote(event.target.value)}
                placeholder="Add an internal review note"
              />
            </label>
            <div className="flex justify-end gap-3" style={{ marginTop: 20 }}>
              <button className="btn btn-outline" type="button" onClick={() => setReviewTarget(null)} disabled={reviewing}>
                Cancel
              </button>
              <button
                className={reviewTarget.decision === "approved" ? "btn btn-primary" : "btn btn-danger"}
                type="button"
                onClick={confirmReview}
                disabled={reviewing}
              >
                {reviewing ? "Saving…" : reviewTarget.decision === "approved" ? "Approve payment" : "Reject proof"}
              </button>
            </div>
          </section>
        </div>
      ) : null}
    </>
  );
}

export default HomeownerPurchaseOrdersPage;
