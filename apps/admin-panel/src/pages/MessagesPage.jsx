import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { Link } from "react-router-dom";
import {
  fetchUserDisplayNamesByIds,
  getBidMarketplaceMessageThreads,
  sendBidVendorChatMessageAsFabricator,
  subscribeBidVendorChatMessages,
} from "../firebase/services";

function firstString(obj, keys, fallback = "—") {
  for (const key of keys) {
    const v = obj?.[key];
    if (typeof v === "string" && v.trim()) return v.trim();
  }
  return fallback;
}

function initials(name) {
  const s = String(name ?? "")
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (!s.length) return "?";
  if (s.length === 1) return s[0].slice(0, 2).toUpperCase();
  return (s[0][0] + s[s.length - 1][0]).toUpperCase();
}

function toJsDate(value) {
  if (!value) return null;
  if (typeof value.toDate === "function") {
    try {
      const d = value.toDate();
      return d instanceof Date && !Number.isNaN(d.getTime()) ? d : null;
    } catch {
      return null;
    }
  }
  const d = new Date(value);
  return Number.isNaN(d.getTime()) ? null : d;
}

function formatShortListTime(value) {
  const d = toJsDate(value);
  if (!d) return "";
  const now = new Date();
  const sameDay =
    d.getDate() === now.getDate() &&
    d.getMonth() === now.getMonth() &&
    d.getFullYear() === now.getFullYear();
  if (sameDay) {
    return new Intl.DateTimeFormat("en-PK", { timeStyle: "short" }).format(d);
  }
  const diff = now.getTime() - d.getTime();
  if (diff < 7 * 24 * 60 * 60 * 1000) {
    return new Intl.DateTimeFormat("en-PK", { weekday: "short" }).format(d);
  }
  return new Intl.DateTimeFormat("en-PK", { month: "short", day: "numeric" }).format(d);
}

function formatBubbleTime(value) {
  const d = toJsDate(value);
  if (!d) return "";
  return new Intl.DateTimeFormat("en-PK", { timeStyle: "short" }).format(d);
}

function formatDaySeparator(value) {
  const d = toJsDate(value);
  if (!d) return "";
  return new Intl.DateTimeFormat("en-PK", { dateStyle: "medium" }).format(d);
}

function dayKey(value) {
  const d = toJsDate(value);
  if (!d) return "";
  return `${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`;
}

function previewText(text, max = 72) {
  const s = String(text ?? "").trim();
  if (!s) return "No messages yet";
  return s.length > max ? `${s.slice(0, max)}…` : s;
}

function MessagesPage() {
  const [threads, setThreads] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [search, setSearch] = useState("");

  const [activeThread, setActiveThread] = useState(null);
  const [messages, setMessages] = useState([]);
  const [loadingMessages, setLoadingMessages] = useState(false);
  const [messageError, setMessageError] = useState("");
  const [nameByUid, setNameByUid] = useState(() => new Map());
  const [chatTab, setChatTab] = useState("chat");
  const [narrowDetail, setNarrowDetail] = useState(false);
  const [composeText, setComposeText] = useState("");
  const [sending, setSending] = useState(false);
  const [sendError, setSendError] = useState("");
  const streamEndRef = useRef(null);

  const loadThreads = useCallback(async (opts = {}) => {
    const silent = opts.silent === true;
    try {
      if (!silent) {
        setLoading(true);
      }
      setError("");
      const list = await getBidMarketplaceMessageThreads(200);
      setThreads(list);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Failed to load message threads.");
    } finally {
      if (!silent) {
        setLoading(false);
      }
    }
  }, []);

  useEffect(() => {
    loadThreads();
  }, [loadThreads]);

  useEffect(() => {
    const id = window.setInterval(() => {
      loadThreads({ silent: true });
    }, 60000);
    return () => window.clearInterval(id);
  }, [loadThreads]);

  const filtered = useMemo(() => {
    return threads.filter((t) => {
      const q = search.trim().toLowerCase();
      if (!q) return true;
      const hay = [
        t.bidProjectId,
        t.projectTitle,
        t.homeownerName,
        t.homeownerPhone,
        t.vendorName,
        t.vendorId,
        t.lastMessagePreview,
      ]
        .filter(Boolean)
        .join(" ")
        .toLowerCase();
      return hay.includes(q);
    });
  }, [threads, search]);

  const selectThread = useCallback(
    (t, opts = {}) => {
      const { openMobileDetail = true } = opts;
      setActiveThread(t);
      setMessages([]);
      setNameByUid(new Map());
      setComposeText("");
      setSendError("");
      setMessageError("");
      if (
        openMobileDetail &&
        typeof window !== "undefined" &&
        window.matchMedia("(max-width: 767px)").matches
      ) {
        setNarrowDetail(true);
      }
    },
    [],
  );

  useEffect(() => {
    if (!activeThread) {
      setMessages([]);
      setLoadingMessages(false);
      return;
    }

    const threadKey = activeThread.threadKey;
    setLoadingMessages(true);
    setMessageError("");

    const unsub = subscribeBidVendorChatMessages(
      activeThread.bidProjectId,
      activeThread.vendorId,
      400,
      (list) => {
        setMessages(list);
        setLoadingMessages(false);
        setMessageError("");
        setThreads((prev) =>
          prev.map((row) => {
            if (row.threadKey !== threadKey) return row;
            if (!list.length) {
              return { ...row, lastMessagePreview: "(No messages yet)", lastMessageAt: null };
            }
            const last = list[list.length - 1];
            return {
              ...row,
              lastMessagePreview: String(last.text ?? "").trim() || "—",
              lastMessageAt: last.createdAt ?? row.lastMessageAt,
            };
          }),
        );
        const senderIds = [...new Set(list.map((m) => String(m.senderId ?? "").trim()).filter(Boolean))];
        if (senderIds.length) {
          fetchUserDisplayNamesByIds(senderIds).then((namesMap) => {
            setNameByUid((prev) => {
              const next = new Map(prev);
              namesMap.forEach((v, k) => next.set(k, v));
              return next;
            });
          });
        }
      },
      (err) => {
        setMessageError(err instanceof Error ? err.message : "Failed to subscribe to messages.");
        setLoadingMessages(false);
      },
    );

    return () => {
      unsub();
    };
  }, [activeThread?.bidProjectId, activeThread?.vendorId, activeThread?.threadKey]);

  function backToList() {
    setNarrowDetail(false);
  }

  useEffect(() => {
    if (loadingMessages || !messages.length) return;
    streamEndRef.current?.scrollIntoView({ behavior: "smooth" });
  }, [messages, loadingMessages]);

  function handleSendMessage(e) {
    e.preventDefault();
    if (!activeThread || sending) return;
    const body = composeText.trim();
    if (!body) return;
    setSending(true);
    setSendError("");
    void (async () => {
      try {
        await sendBidVendorChatMessageAsFabricator(activeThread.bidProjectId, activeThread.vendorId, body);
        setComposeText("");
      } catch (err) {
        setSendError(err instanceof Error ? err.message : "Failed to send message.");
      } finally {
        setSending(false);
      }
    })();
  }

  useEffect(() => {
    if (loading || error) return;
    if (filtered.length === 0) {
      setActiveThread(null);
      setMessages([]);
      return;
    }
    if (!activeThread) {
      selectThread(filtered[0], { openMobileDetail: false });
      return;
    }
    const ok = filtered.some((x) => x.threadKey === activeThread.threadKey);
    if (!ok) {
      selectThread(filtered[0], { openMobileDetail: false });
    }
  }, [loading, error, filtered, activeThread, selectThread]);

  function senderLabel(t, msg) {
    const sid = String(msg.senderId ?? "").trim();
    if (!sid) return "Unknown";
    if (sid === t.homeownerId) return t.homeownerName || "Homeowner";
    if (sid === t.vendorId) return t.vendorName || "Fabricator";
    return nameByUid.get(sid) || sid;
  }

  function isHomeownerMessage(t, msg) {
    return String(msg.senderId ?? "").trim() === t.homeownerId;
  }

  const messageNodes = [];
  if (activeThread && messages.length > 0) {
    let lastDay = "";
    for (let i = 0; i < messages.length; i++) {
      const m = messages[i];
      const dk = dayKey(m.createdAt);
      if (dk && dk !== lastDay) {
        lastDay = dk;
        messageNodes.push(
          <li key={`day-${dk}-${i}`} className="messages-module-daysep" aria-hidden>
            <span>{formatDaySeparator(m.createdAt)}</span>
          </li>,
        );
      }
      const text = firstString(m, ["text", "message", "body"], "");
      const fromHo = isHomeownerMessage(activeThread, m);
      messageNodes.push(
        <li
          key={m.id}
          className={`messages-module-msg ${fromHo ? "messages-module-msg--in" : "messages-module-msg--out"}`}
        >
          <div className="messages-module-msg-inner">
            <div className="messages-module-msg-avatar" aria-hidden>
              {initials(fromHo ? activeThread.homeownerName : activeThread.vendorName)}
            </div>
            <div className="messages-module-msg-col">
              <div className="messages-module-msg-head">
                <span className="messages-module-msg-name">
                  {senderLabel(activeThread, m)}
                  {!fromHo && m.source === "admin_panel" ? (
                    <span className="messages-module-admin-pill"> Admin</span>
                  ) : null}
                </span>
                <span className="messages-module-msg-time">{formatBubbleTime(m.createdAt)}</span>
              </div>
              <div className="messages-module-bubble">{text || "—"}</div>
            </div>
          </div>
        </li>,
      );
    }
  }

  return (
    <>
      <header className="section section-row">
        <div>
          <h2>Messages</h2>
          <p className="muted">
            Homeowner ↔ fabricator chats on bid marketplace projects (same threads as Proposals &amp; Bids in the
            homeowner app).
          </p>
        </div>
        <button className="btn btn-outline" type="button" onClick={() => loadThreads({ silent: true })}>
          Refresh
        </button>
      </header>

      <section className="card messages-module-card">
        <div className="messages-module-toolbar">
          <label className="ig-field messages-module-search">
            <span className="ig-field-label">Search</span>
            <input
              className="ig-input"
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Project, homeowner, fabricator…"
            />
          </label>
          <p className="muted small messages-module-stat">
            Threads: {threads.length} · Showing: {filtered.length}
          </p>
        </div>

        {loading ? <p className="muted messages-module-pad">Loading threads…</p> : null}
        {!loading && error ? <p className="error messages-module-pad">{error}</p> : null}
        {!loading && !error && filtered.length === 0 ? (
          <p className="muted messages-module-pad">
            No threads yet. Threads appear when a fabricator submits a bid on a posted project.
          </p>
        ) : null}

        {!loading && !error && filtered.length > 0 ? (
          <div
            className={`messages-module ${narrowDetail ? "messages-module--detail" : ""}`}
          >
            <aside className="messages-module-sidebar">
              <ul className="messages-module-thread-list">
                {filtered.map((t) => {
                  const active = activeThread?.threadKey === t.threadKey;
                  return (
                    <li key={t.threadKey}>
                      <button
                        type="button"
                        className={`messages-module-thread ${active ? "messages-module-thread--active" : ""}`}
                        onClick={() => selectThread(t)}
                      >
                        <div className="messages-module-thread-avatar" aria-hidden>
                          {initials(t.projectTitle)}
                        </div>
                        <div className="messages-module-thread-body">
                          <div className="messages-module-thread-top">
                            <span className="messages-module-thread-title">{t.projectTitle}</span>
                            <time className="messages-module-thread-time">
                              {formatShortListTime(t.lastMessageAt) || "—"}
                            </time>
                          </div>
                          <p className="messages-module-thread-sub">
                            {t.homeownerName} · {t.vendorName}
                          </p>
                          <p className="messages-module-thread-preview">{previewText(t.lastMessagePreview)}</p>
                        </div>
                      </button>
                    </li>
                  );
                })}
              </ul>
            </aside>

            <main className="messages-module-main">
              {activeThread ? (
                <>
                  <div className="messages-module-chathead">
                    <button
                      type="button"
                      className="messages-module-back btn btn-ghost"
                      onClick={backToList}
                      aria-label="Back to threads"
                    >
                      ← Back
                    </button>
                    <div className="messages-module-chathead-info">
                      <h3 className="messages-module-chathead-title">{activeThread.projectTitle}</h3>
                      <p className="messages-module-chathead-meta muted small">
                        {activeThread.homeownerName} ↔ {activeThread.vendorName}
                      </p>
                    </div>
                  </div>

                  <div className="messages-module-tabs" role="tablist">
                    <button
                      type="button"
                      role="tab"
                      aria-selected={chatTab === "chat"}
                      className={`messages-module-tab ${chatTab === "chat" ? "messages-module-tab--on" : ""}`}
                      onClick={() => setChatTab("chat")}
                    >
                      Chat
                    </button>
                    <button
                      type="button"
                      role="tab"
                      aria-selected={chatTab === "media"}
                      className={`messages-module-tab ${chatTab === "media" ? "messages-module-tab--on" : ""}`}
                      onClick={() => setChatTab("media")}
                    >
                      Media
                    </button>
                  </div>

                  {chatTab === "chat" ? (
                    <div className="messages-module-stream-wrap">
                      {messageError ? <p className="error messages-module-pad">{messageError}</p> : null}
                      {loadingMessages && messages.length === 0 ? (
                        <p className="muted messages-module-pad">Connecting…</p>
                      ) : null}
                      {!loadingMessages && !messageError && messages.length === 0 ? (
                        <p className="muted messages-module-empty">No messages in this thread yet.</p>
                      ) : null}
                      {!loadingMessages && !messageError && messages.length > 0 ? (
                        <ol className="messages-module-stream">
                          {messageNodes}
                          <li ref={streamEndRef} className="messages-module-scroll-end" aria-hidden />
                        </ol>
                      ) : null}
                    </div>
                  ) : (
                    <div className="messages-module-media-placeholder muted">
                      No media attachments in this thread (text-only chat).
                    </div>
                  )}

                  <form className="messages-module-composer" onSubmit={handleSendMessage}>
                    <p className="messages-module-composer-label muted small">
                      Reply as fabricator — messages appear to the homeowner like the fabricator app.
                    </p>
                    {sendError ? <p className="error messages-module-send-error">{sendError}</p> : null}
                    <div className="messages-module-composer-row">
                      <textarea
                        className="ig-input messages-module-composer-input"
                        rows={3}
                        placeholder="Type a message…"
                        value={composeText}
                        maxLength={8000}
                        disabled={sending}
                        onChange={(e) => setComposeText(e.target.value)}
                        onKeyDown={(e) => {
                          if (e.key === "Enter" && !e.shiftKey) {
                            e.preventDefault();
                            void handleSendMessage(e);
                          }
                        }}
                      />
                      <button type="submit" className="btn btn-accent messages-module-send-btn" disabled={sending || !composeText.trim()}>
                        {sending ? "Sending…" : "Send"}
                      </button>
                    </div>
                  </form>
                </>
              ) : (
                <div className="messages-module-empty-main muted">
                  Select a conversation from the list.
                </div>
              )}
            </main>
          </div>
        ) : null}

        <p className="muted small messages-module-footer">
          Related: <Link to="/bid-eye">Bid Eye</Link> for project listings and bids.
        </p>
      </section>
    </>
  );
}

export default MessagesPage;
