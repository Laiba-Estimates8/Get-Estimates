import { useEffect, useRef, useState } from "react";
import { sendChatMessage } from "../../lib/groqClient";
import { buildDesignEstimate, isDesignEstimateRequest } from "../../lib/designEstimate";
import { sendSupportChatMessage } from "../../lib/supportChatApi";
import "../../styles/chatbot.css";

const WELCOME = {
  role: "assistant",
  content:
    "Hi! I'm the Get Estimates customer support assistant. To help you properly, what do you need today: category selection, design guidance, estimate pricing, delivery support, or help with an existing project?",
};

const SUGGESTIONS = [
  "I need category guidance",
  "I want an estimate",
  "Help me design my living room",
  "I need delivery support",
];

export function ChatWidget() {
  const [open, setOpen] = useState(false);
  const [messages, setMessages] = useState([WELCOME]);
  const [input, setInput] = useState("");
  const [loading, setLoading] = useState(false);

  const scrollRef = useRef(null);
  const inputRef = useRef(null);

  useEffect(() => {
    if (scrollRef.current) {
      scrollRef.current.scrollTop = scrollRef.current.scrollHeight;
    }
  }, [messages, loading, open]);

  useEffect(() => {
    if (open) {
      inputRef.current?.focus();
    }
  }, [open]);

  useEffect(() => {
    if (!open) return;
    const onKey = (event) => {
      if (event.key === "Escape") setOpen(false);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open]);

  useEffect(() => {
    const onOpenChat = () => setOpen(true);
    window.addEventListener("gechat:open", onOpenChat);
    return () => window.removeEventListener("gechat:open", onOpenChat);
  }, []);

  async function submitMessage(text) {
    const trimmed = text.trim();
    if (!trimmed || loading) return;

    const nextHistory = [...messages, {role: "user", content: trimmed}];
    setMessages(nextHistory);
    setInput("");
    setLoading(true);

    try {
      try {
        await sendSupportChatMessage({
          message: trimmed,
          history: nextHistory.filter((message) => message !== WELCOME),
        });
      } catch {
        // Keep customer-facing chat responsive even if support queue sync fails.
      }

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
        nextHistory.filter((message) => message !== WELCOME),
        trimmed,
        {extraContext},
      );

      setMessages((prev) => [...prev, {role: "assistant", content: reply, design}]);
    } catch (error) {
      console.error("Customer support chat failed", error);
      setMessages((prev) => [
        ...prev,
        {
          role: "assistant",
          content:
            "Sorry, customer support chat is temporarily unavailable. Please try again in a moment, or contact us at hello@getestimates.pk so our team can help directly.",
        },
      ]);
    } finally {
      setLoading(false);
    }
  }

  function handleSubmit(event) {
    event.preventDefault();
    submitMessage(input);
  }

  return (
    <div className="gechat">
      <button
        type="button"
        className={`gechat__launcher${open ? " gechat__launcher--open" : ""}`}
        onClick={() => setOpen((value) => !value)}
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

      {open && (
        <section className="gechat__panel" role="dialog" aria-label="Get Estimates support chat">
          <header className="gechat__header">
            <div className="gechat__header-avatar" aria-hidden="true">
              G
            </div>
            <div className="gechat__header-info">
              <p className="gechat__header-title">Get Estimates Customer Support</p>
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
            {messages.map((message, index) => (
              <div key={index} className="gechat__row">
                <div
                  className={`gechat__msg gechat__msg--${message.role === "user" ? "user" : "bot"}`}
                >
                  {message.content}
                </div>

                {message.design && (
                  <a className="gechat__design-card" href={message.design.link}>
                    {message.design.imageUrl ? (
                      <img
                        className="gechat__design-img"
                        src={message.design.imageUrl}
                        alt={message.design.title}
                        loading="lazy"
                      />
                    ) : null}
                    <span className="gechat__design-info">
                      <span className="gechat__design-cat">{message.design.categoryLabel}</span>
                      <span className="gechat__design-title">{message.design.title}</span>
                      <span className="gechat__design-link">View this design {"->"}</span>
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
                {SUGGESTIONS.map((suggestion) => (
                  <button
                    key={suggestion}
                    type="button"
                    className="gechat__chip"
                    onClick={() => submitMessage(suggestion)}
                  >
                    {suggestion}
                  </button>
                ))}
              </div>
            )}
          </div>

          <form className="gechat__inputbar" onSubmit={handleSubmit}>
            <input
              ref={inputRef}
              type="text"
              value={input}
              onChange={(event) => setInput(event.target.value)}
              placeholder="Tell me your category, room, budget, or support question..."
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

          <p className="gechat__footnote">Question-led customer support for categories, inspiration, estimates and delivery · Powered by AI</p>
        </section>
      )}
    </div>
  );
}
