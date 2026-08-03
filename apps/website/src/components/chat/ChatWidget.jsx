import { useEffect, useRef, useState } from "react";
import { sendChatMessage } from "../../lib/groqClient";
import "../../styles/chatbot.css";

const INITIAL_MESSAGES = [
  {
    role: "assistant",
    content:
      "Hi, I am the Get Estimates AI Assistant. I can help with estimate steps, measurements, design categories, and support guidance. For real prices, our Support Team will confirm after reviewing your details.",
  },
];

const SUGGESTIONS = [
  "I need exact price",
  "How to get estimate?",
  "Ceiling design help",
  "Talk to support",
];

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
    const nextMessages = [...messages, userMessage];
    setMessages(nextMessages);
    setInput("");
    setSending(true);
    setError("");

    try {
      const reply = await sendChatMessage(messages, text);
      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content:
            reply ||
            "I want to make sure you get the right help. Please talk to our Support Team so they can review your details properly.",
        },
      ]);
    } catch {
      setError("Chat is not available right now. Please try again or contact Support Team.");
      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content:
            "I want to make sure you get the right help. Please talk to our Support Team so they can review your details properly.",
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
        {open ? (
          <span className="gechat__close-mark" aria-hidden="true">
            ×
          </span>
        ) : (
          <img
            src="/ai-assistant-robot-original.png?v=1"
            alt=""
            className="gechat__robot-icon"
            aria-hidden="true"
          />
        )}
        {!open && <span className="gechat__launcher-ping" aria-hidden="true" />}
        {!open && <span className="gechat__launcher-caption">Ask AI · Support</span>}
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
              AI
            </div>
            <div className="gechat__header-info">
              <h2 className="gechat__header-title">Get Estimates Assistant</h2>
              <p className="gechat__header-status">
                <span className="gechat__status-dot" />
                AI support now · real prices by Support Team
              </p>
            </div>
            <button
              type="button"
              className="gechat__header-close"
              onClick={() => setOpen(false)}
              aria-label="Close chat"
            >
              ×
            </button>
          </header>

          <div className="gechat__body" ref={bodyRef}>
            {messages.map((message, index) => (
              <div
                className={`gechat__msg gechat__msg--${
                  message.role === "user" ? "user" : "bot"
                }`}
                key={`${message.role}-${index}`}
              >
                {message.content}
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
              value={input}
              onChange={(event) => setInput(event.target.value)}
              placeholder="Ask about estimates, designs, or support..."
              aria-label="Message"
              disabled={sending}
            />
            <button className="gechat__send" type="submit" disabled={sending || !input.trim()}>
              ➤
            </button>
          </form>
          <p className="gechat__footnote">
            AI gives guidance only. Support Team confirms real prices.
          </p>
        </section>
      ) : null}
    </div>
  );
}
