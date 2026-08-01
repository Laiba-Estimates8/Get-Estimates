import { useEffect, useState } from "react";
import "../../styles/chatbot.css";

export const AUDIT_ASSISTANT_URL =
  "https://get-estimates-audit-chatbot.safiullah3056.chatgpt.site?embed=1";

export function ChatWidget() {
  const [open, setOpen] = useState(false);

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

  return (
    <div className="gechat gechat--embedded">
      <button
        type="button"
        className={`gechat__launcher${open ? " gechat__launcher--open" : ""}`}
        onClick={() => setOpen((current) => !current)}
        aria-label={open ? "Close Estimate Audit Assistant" : "Ask AI Assistant in Urdu or English | اردو یا انگریزی میں پوچھیں"}
        aria-expanded={open}
        aria-controls="get-estimates-audit-assistant"
      >
        {open ? (
          <span className="gechat__close-mark" aria-hidden="true">×</span>
        ) : (
          <img
            src="/ai-assistant-robot-original.png?v=1"
            alt=""
            className="gechat__robot-icon"
            aria-hidden="true"
          />
        )}
        {!open && <span className="gechat__launcher-ping" aria-hidden="true" />}
        {!open && <span className="gechat__launcher-caption">Ask AI · اردو / Eng</span>}
      </button>

      {open ? (
        <section
          className="gechat__panel gechat__panel--embedded"
          id="get-estimates-audit-assistant"
          role="dialog"
          aria-label="Get Estimates Audit Assistant - Urdu & English AI"
        >
          <div className="gechat__lang-badge" aria-hidden="true">
            <span className="gechat__lang-dot" />
            <span>اردو | Eng AI</span>
          </div>
          <button
            type="button"
            className="gechat__close-overlay"
            onClick={() => setOpen(false)}
            aria-label="Close Estimate Audit Assistant"
          >
            ×
          </button>
          <div className="gechat__iframe-viewport">
            <iframe
              className="gechat__iframe"
              src={AUDIT_ASSISTANT_URL}
              title="Get Estimates Audit Assistant (Urdu & English)"
              loading="lazy"
              allow="clipboard-write"
            />
          </div>
        </section>
      ) : null}
    </div>
  );
}
