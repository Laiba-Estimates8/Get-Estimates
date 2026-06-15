import { useEffect, useRef, useState } from "react";
import { sendChatMessage } from "../../lib/groqClient";
import { buildDesignEstimate, isDesignEstimateRequest } from "../../lib/designEstimate";
import "../../styles/chatbot.css";

const WELCOME = {
  role: "assistant",
  content:
    "Hi! 👋 I'm Get Estimates, your Get Estimates assistant — here 24/7. Ask me about furniture, room styling, pricing estimates, delivery, or finding the right piece for your space.",
};

const SUGGESTIONS = [
  "Help me pick a living room sofa",
  "How do estimates work?",
  "What categories do you have?",
  "Delivery & returns info",
];

export function ChatWidget() {
  const [open, setOpen] = useState(false);
  const [messages, setMessages] = useState([WELCOME]);
  const [input, setInput] = useState("");
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState("");

  const scrollRef = useRef(null);
  const inputRef = useRef(null);

  // Auto-scroll to the newest message.
  useEffect(() => {
    if (scrollRef.current) {
      scrollRef.current.scrollTop = scrollRef.current.scrollHeight;
    }
  }, [messages, loading, open]);

  // Focus the input when the panel opens.
  useEffect(() => {
    if (open) {
      inputRef.current?.focus();
    }
  }, [open]);

  // Close on Escape.
  useEffect(() => {
    if (!open) return;
    const onKey = (e) => {
      if (e.key === "Escape") setOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open]);

  // Allow other parts of the site to open the chat programmatically.
  useEffect(() => {
    const onOpenChat = () => setOpen(true);
    window.addEventListener("gechat:open", onOpenChat);
    return () => window.removeEventListener("gechat:open", onOpenChat);
  }, []);

  async function submitMessage(text) {
    const trimmed = text.trim();
    if (!trimmed || loading) return;

    setError("");
    const nextHistory = [...messages, { role: "user", content: trimmed }];
    setMessages(nextHistory);
    setInput("");
    setLoading(true);

    try {
      // For home-design estimate requests, pull a real design from the
      // Inspiration Gallery to ground the estimate and show it as a card.
      let extraContext = "";
      let design = null;
      if (isDesignEstimateRequest(trimmed)) {
        const estimate = await buildDesignEstimate(trimmed);
        if (estimate) {
          extraContext = estimate.context;
          design = estimate.design;
        }
      }

      const reply = await sendChatMessage(
        nextHistory.filter((m) => m !== WELCOME),
        trimmed,
        { extraContext },
      );
      setMessages((prev) => [...prev, { role: "assistant", content: reply, design }]);
    } catch (err) {
      setError(err.message || "Something went wrong. Please try again.");
      setMessages((prev) => [
        ...prev,
        {
          role: "assistant",
          content:
            "Sorry, I'm having trouble responding right now. Please try again in a moment, or email safi.operationskhirki@gmail.com.",
        },
      ]);
    } finally {
      setLoading(false);
    }
  }

  function handleSubmit(e) {
    e.preventDefault();
    submitMessage(input);
  }

  return (
    <div className="gechat">
      {/* Floating launcher button */}
      <button
        type="button"
        className={`gechat__launcher${open ? " gechat__launcher--open" : ""}`}
        onClick={() => setOpen((v) => !v)}
        aria-label={open ? "Close chat" : "Open chat support"}
        aria-expanded={open}
      >
        {open ? (
          <svg viewBox="0 0 24 24" aria-hidden="true" width="26" height="26">
            <path
              d="M6 6l12 12M18 6L6 18"
              stroke="currentColor"
              strokeWidth="2.2"
              strokeLinecap="round"
              fill="none"
            />
          </svg>
        ) : (
          <svg viewBox="0 0 24 24" aria-hidden="true" width="26" height="26">
            <path
              d="M4 4h16a1 1 0 0 1 1 1v11a1 1 0 0 1-1 1H9l-5 4V5a1 1 0 0 1 1-1Z"
              fill="currentColor"
            />
          </svg>
        )}
        {!open && <span className="gechat__launcher-ping" aria-hidden="true" />}
      </button>

      {/* Chat panel */}
      {open && (
        <section className="gechat__panel" role="dialog" aria-label="Get Estimates support chat">
          <header className="gechat__header">
            <div className="gechat__header-avatar" aria-hidden="true">
              M
            </div>
            <div className="gechat__header-info">
              <p className="gechat__header-title">Get Estimates Assistant</p>
              <p className="gechat__header-status">
                <span className="gechat__status-dot" aria-hidden="true" />
                Online · replies in seconds
              </p>
            </div>
            <button
              type="button"
              className="gechat__header-close"
              onClick={() => setOpen(false)}
              aria-label="Close chat"
            >
              <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true">
                <path
                  d="M6 6l12 12M18 6L6 18"
                  stroke="currentColor"
                  strokeWidth="2"
                  strokeLinecap="round"
                  fill="none"
                />
              </svg>
            </button>
          </header>

          <div className="gechat__body" ref={scrollRef}>
            {messages.map((m, i) => (
              <div key={i} className="gechat__row">
                <div
                  className={`gechat__msg gechat__msg--${m.role === "user" ? "user" : "bot"}`}
                >
                  {m.content}
                </div>

                {m.design && (
                  <a className="gechat__design-card" href={m.design.link}>
                    {m.design.imageUrl ? (
                      <img
                        className="gechat__design-img"
                        src={m.design.imageUrl}
                        alt={m.design.title}
                        loading="lazy"
                      />
                    ) : null}
                    <span className="gechat__design-info">
                      <span className="gechat__design-cat">{m.design.categoryLabel}</span>
                      <span className="gechat__design-title">{m.design.title}</span>
                      <span className="gechat__design-link">View this design →</span>
                    </span>
                  </a>
                )}
              </div>
            ))}

            {loading && (
              <div className="gechat__msg gechat__msg--bot gechat__msg--typing" aria-label="Assistant is typing">
                <span className="gechat__dot" />
                <span className="gechat__dot" />
                <span className="gechat__dot" />
              </div>
            )}

            {messages.length === 1 && !loading && (
              <div className="gechat__suggestions">
                {SUGGESTIONS.map((s) => (
                  <button
                    key={s}
                    type="button"
                    className="gechat__chip"
                    onClick={() => submitMessage(s)}
                  >
                    {s}
                  </button>
                ))}
              </div>
            )}
          </div>

          {error && <p className="gechat__error">{error}</p>}

          <form className="gechat__inputbar" onSubmit={handleSubmit}>
            <input
              ref={inputRef}
              type="text"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              placeholder="Ask about furniture, estimates, delivery…"
              aria-label="Type your message"
              maxLength={500}
            />
            <button
              type="submit"
              className="gechat__send"
              disabled={loading || !input.trim()}
              aria-label="Send message"
            >
              <svg viewBox="0 0 24 24" width="20" height="20" aria-hidden="true">
                <path d="M3.4 20.4 21 12 3.4 3.6 3.4 10l11 2-11 2z" fill="currentColor" />
              </svg>
            </button>
          </form>

          <p className="gechat__footnote">Furniture, décor & estimates only · Powered by AI</p>
        </section>
      )}
    </div>
  );
}
