import { useEffect, useRef, useState } from "react";
import { sendSupportChatMessage } from "../../lib/supportChatApi";
import "../../styles/chatbot.css";

const INITIAL_MESSAGES = [
  {
    role: "assistant",
    content:
      "Assalam-o-Alaikum, welcome to Get Estimates.\n\nI can guide you with design ideas, measurements, materials, and estimate requirements.\n\nFor real prices and architecture or interior designing, our Support Team will review your details.",
  },
];

const SUGGESTIONS = ["Design guidance", "Interior designing", "House maps", "Talk to Support Team"];

function DesignReferenceCard({ design }) {
  if (!design) return null;

  return (
    <a className="gechat__design-card" href={design.link} target="_self">
      {design.imageUrl ? <img className="gechat__design-img" src={design.imageUrl} alt={design.title} /> : null}
      <span className="gechat__design-info">
        <span className="gechat__design-cat">{design.categoryLabel}</span>
        <span className="gechat__design-title">{design.title}</span>
        <span className="gechat__design-link">Open Inspiration Gallery</span>
      </span>
    </a>
  );
}

export function ChatWidget() {
  const [open, setOpen] = useState(false);
  const [messages, setMessages] = useState(INITIAL_MESSAGES);
  const [input, setInput] = useState("");
  const [sending, setSending] = useState(false);
  const [error, setError] = useState("");
  const bodyRef = useRef(null);

  useEffect(() => {
    const openChat = () => setOpen(true);
    const closeOnEscape = (event) => {
      if (event.key === "Escape") setOpen(false);
    };

    window.addEventListener("gechat:open", openChat);
    window.addEventListener("keydown", closeOnEscape);
    return () => {
      window.removeEventListener("gechat:open", openChat);
      window.removeEventListener("keydown", closeOnEscape);
    };
  }, []);

  useEffect(() => {
    if (!bodyRef.current) return;
    bodyRef.current.scrollTop = bodyRef.current.scrollHeight;
  }, [messages, sending, open]);

  async function submitMessage(nextInput = input) {
    const text = nextInput.trim();
    if (!text || sending) return;

    const userMessage = { role: "user", content: text };
    const historyForApi = [...messages, userMessage];
    setMessages(historyForApi);
    setInput("");
    setSending(true);
    setError("");

    try {
      const reply = await sendSupportChatMessage({
        history: historyForApi,
        message: text,
      });
      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content:
            reply?.content ||
            "Please talk to our Support Team so they can review your details properly.",
          design: reply?.design || null,
        },
      ]);
    } catch {
      setError("Chat is not available right now. Please try again or contact Support Team.");
      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content: "Please talk to our Support Team so they can review your request.",
        },
      ]);
    } finally {
      setSending(false);
    }
  }

  return (
    <div className="gechat">
      <button
        type="button"
        className={`gechat__launcher${open ? " gechat__launcher--open" : ""}`}
        onClick={() => setOpen((current) => !current)}
        aria-label={open ? "Close Get Estimates chat" : "Ask Get Estimates AI Assistant"}
        aria-expanded={open}
        aria-controls="get-estimates-chatbot"
      >
        <span className="gechat__launcher-orbit" aria-hidden="true" />
        <span className="gechat__launcher-symbol" aria-hidden="true">
          AI
        </span>
        {!open && <span className="gechat__launcher-caption">Ask AI / Support</span>}
      </button>

      {open ? (
        <section
          className="gechat__panel"
          id="get-estimates-chatbot"
          role="dialog"
          aria-label="Get Estimates AI Assistant"
        >
          <header className="gechat__header">
            <div className="gechat__header-avatar" aria-hidden="true">
              <span>AI</span>
            </div>
            <div className="gechat__header-info">
              <span className="gechat__eyebrow">GET ESTIMATES / SUPPORT DESK</span>
              <h2 className="gechat__header-title">Design Concierge</h2>
              <p className="gechat__header-status">
                <span className="gechat__status-dot" /> AI guidance, human-confirmed prices
              </p>
            </div>
            <button
              type="button"
              className="gechat__header-close"
              onClick={() => setOpen(false)}
              aria-label="Close chat"
            >
              x
            </button>
          </header>

          <div className="gechat__body" ref={bodyRef}>
            <div className="gechat__body-intro">
              <span className="gechat__intro-line" />
              <span>Tell us what you are building</span>
            </div>

            {messages.map((message, index) => (
              <div
                className={`gechat__row gechat__row--${
                  message.role === "user" ? "user" : "bot"
                }`}
                key={`${message.role}-${index}`}
              >
                {message.role === "assistant" ? (
                  <span className="gechat__msg-label">GET ESTIMATES AI</span>
                ) : null}
                <div
                  className={`gechat__msg gechat__msg--${
                    message.role === "user" ? "user" : "bot"
                  }`}
                >
                  {message.content}
                </div>
                <DesignReferenceCard design={message.design} />
              </div>
            ))}

            {sending ? (
              <div className="gechat__msg gechat__msg--bot gechat__msg--typing">
                <span className="gechat__dot" />
                <span className="gechat__dot" />
                <span className="gechat__dot" />
              </div>
            ) : null}

            {messages.length === INITIAL_MESSAGES.length && !sending ? (
              <div className="gechat__suggestions" aria-label="Suggested questions">
                {SUGGESTIONS.map((suggestion) => (
                  <button
                    className="gechat__chip"
                    type="button"
                    key={suggestion}
                    onClick={() => submitMessage(suggestion)}
                  >
                    {suggestion}
                  </button>
                ))}
              </div>
            ) : null}
          </div>

          {error ? <p className="gechat__error">{error}</p> : null}

          <form
            className="gechat__inputbar"
            onSubmit={(event) => {
              event.preventDefault();
              submitMessage();
            }}
          >
            <input
              className="gechat__text-input"
              value={input}
              onChange={(event) => setInput(event.target.value)}
              placeholder="Ask about your project..."
              aria-label="Message"
              disabled={sending}
            />
            <button className="gechat__send" type="submit" disabled={sending || !input.trim()} aria-label="Send message">
              -&gt;
            </button>
          </form>

          <p className="gechat__footnote">Type your message and our Support Team will review the details.</p>
        </section>
      ) : null}
    </div>
  );
}
