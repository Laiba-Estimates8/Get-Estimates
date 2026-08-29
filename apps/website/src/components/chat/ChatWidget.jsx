import { useEffect, useRef, useState } from "react";
import {
  createSupportHandoff,
  getSupportSessionId,
  sendSupportChatMessage,
  submitSupportFeedback,
} from "../../lib/supportChatApi";
import "../../styles/chatbot.css";

const INITIAL_MESSAGES = [
  {
    role: "assistant",
    content:
      "Assalam-o-Alaikum, welcome to Get Estimates.\n\nI’m your Design Concierge. What are you working on today — an estimate, a design, measurements, or something else?\n\nTell me the issue you’re facing and I’ll guide you with the next best step. If you need a human expert, I’ll connect you with our Support Team on WhatsApp.",
    ui: {
      kind: "guidance",
      title: "How can I help?",
      items: ["Material and design suggestions", "Estimate preparation", "Support Team connection"],
      actions: [
        {id: "materials", label: "Material suggestions", type: "quick_reply", value: "Suggest suitable materials for my project"},
        {id: "estimate", label: "Prepare an estimate", type: "quick_reply", value: "Help me prepare my estimate"},
        {id: "support", label: "Talk to Support", type: "quick_reply", value: "Talk to Support Team"},
      ],
    },
  },
];

const SUGGESTIONS = ["Design guidance", "Interior designing", "House maps", "Talk to Support Team"];
const PROFILE_STORAGE_KEY = "ge_chat_profile";
const CHANNEL_STORAGE_KEY = "ge_chat_channel";
const CHAT_STATE_STORAGE_KEY = "ge_chat_state_v2";
const WHATSAPP_NUMBER = import.meta.env?.VITE_WHATSAPP_NUMBER?.toString().replace(/\D/g, "") || "923111780222";

function readStoredProfile() {
  try {
    const stored = window.localStorage.getItem(PROFILE_STORAGE_KEY);
    return stored ? JSON.parse(stored) : null;
  } catch {
    return null;
  }
}

function readStoredChannel() {
  try {
    return window.localStorage.getItem(CHANNEL_STORAGE_KEY);
  } catch {
    return null;
  }
}

function readStoredChatState() {
  try {
    const stored = JSON.parse(window.localStorage.getItem(CHAT_STATE_STORAGE_KEY) || "null");
    if (!stored || !Array.isArray(stored.messages)) return null;
    return {
      ...stored,
      messages: stored.messages
        .filter((message) => message && ["user", "assistant"].includes(message.role) && typeof message.content === "string")
        .slice(-60),
    };
  } catch {
    return null;
  }
}

function buildWhatsAppUrl(profile, identifiers = {}, projectSummary = "") {
  const referenceLine = identifiers.handoffReference ? `\nSupport reference: ${identifiers.handoffReference}` : "";
  const chatLine = identifiers.chatId ? `\nChat ID: ${identifiers.chatId}` : "";
  const ticketLine = identifiers.ticketId ? `\nSupport ticket: ${identifiers.ticketId}` : "";
  const summaryLine = projectSummary ? `\nProject summary: ${projectSummary}` : "";
  const message = `Assalam-o-Alaikum Get Estimates Support Team.\n\nMy name is ${profile?.fullName || "a website visitor"}.${summaryLine}${chatLine}${ticketLine}${referenceLine}\n\nI have already discussed my requirements with the Get Estimates AI Assistant. My conversation and project context have been shared with the Support Team. Please continue from there and let me know if you need any remaining details.`;
  const encodedMessage = encodeURIComponent(message);
  return WHATSAPP_NUMBER
    ? `https://wa.me/${WHATSAPP_NUMBER}?text=${encodedMessage}`
    : `https://api.whatsapp.com/send?text=${encodedMessage}`;
}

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

function StructuredResponseCard({ ui, chatId, ticketId, onAction }) {
  if (!ui) return null;
  return (
    <div className={`gechat__response-card gechat__response-card--${ui.kind || "guidance"}`}>
      <div className="gechat__response-card-head">
        <strong>{ui.title || "Next step"}</strong>
        {ticketId ? <span>{ticketId}</span> : null}
      </div>
      {ui.subtitle ? <p>{ui.subtitle}</p> : null}
      {Array.isArray(ui.items) && ui.items.length ? (
        <ul>{ui.items.map((item) => <li key={item}>{item}</li>)}</ul>
      ) : null}
      {Array.isArray(ui.actions) && ui.actions.length ? (
        <div className="gechat__response-actions">
          {ui.actions.map((action) => (
            <button type="button" key={action.id} onClick={() => onAction(action, { chatId, ticketId })}>
              {action.label}
            </button>
          ))}
        </div>
      ) : null}
    </div>
  );
}

export function ChatWidget() {
  const restoredChat = readStoredChatState();
  const [open, setOpen] = useState(false);
  const [messages, setMessages] = useState(() => restoredChat?.messages?.length ? restoredChat.messages : INITIAL_MESSAGES);
  const [input, setInput] = useState("");
  const [sending, setSending] = useState(false);
  const [error, setError] = useState("");
  const [profile, setProfile] = useState(() => readStoredProfile());
  const [registration, setRegistration] = useState({ fullName: "", whatsappNumber: "" });
  const [registrationComplete, setRegistrationComplete] = useState(() => Boolean(readStoredProfile()));
  const [showHandoff, setShowHandoff] = useState(() => Boolean(readStoredProfile()) && !readStoredChannel());
  const [customerContext, setCustomerContext] = useState(() => restoredChat?.customerContext || {});
  const bodyRef = useRef(null);
  const chatId = getSupportSessionId();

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

  useEffect(() => {
    try {
      window.localStorage.setItem(CHAT_STATE_STORAGE_KEY, JSON.stringify({
        version: 2,
        chatId,
        profile,
        customerContext,
        messages: messages.slice(-60),
        updatedAt: new Date().toISOString(),
      }));
    } catch {
      // The live chat remains usable when browser storage is unavailable.
    }
  }, [chatId, customerContext, messages, profile]);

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
        userProfile: profile,
        customerContext,
      });
      setCustomerContext((current) => ({
        ...current,
        ...(reply?.context || {}),
        lastCustomerMessage: text,
        lastIntent: reply?.reason || current.lastIntent || "",
      }));
      setMessages((current) => [
        ...current,
        {
          role: "assistant",
          content:
            reply?.content ||
            "Please talk to our Support Team so they can review your details properly.",
          design: reply?.design || null,
          ui: reply?.ui || null,
          mode: reply?.mode || "AI Assistant",
          chatId: reply?.chatId || chatId,
          ticketId: reply?.ticketId || null,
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

  function saveRegistration(event) {
    event.preventDefault();
    const fullName = registration.fullName.trim();
    const whatsappNumber = registration.whatsappNumber.trim();
    if (fullName.length < 2 || whatsappNumber.replace(/\D/g, "").length < 7) {
      setError("Please enter your full name and a valid WhatsApp number.");
      return;
    }

    const nextProfile = { fullName, whatsappNumber };
    window.localStorage.setItem(PROFILE_STORAGE_KEY, JSON.stringify(nextProfile));
    setProfile(nextProfile);
    setCustomerContext((current) => ({...current, customerProfile: nextProfile}));
    setRegistrationComplete(true);
    setShowHandoff(true);
    setError("");
  }

  async function continueToWhatsApp(event) {
    event?.preventDefault?.();
    window.localStorage.setItem(CHANNEL_STORAGE_KEY, "whatsapp");
    const whatsappWindow = window.open("about:blank", "_blank");
    const projectSummary = [...messages]
      .reverse()
      .find((message) => message.role === "user")?.content?.replace(/\s+/g, " ").slice(0, 180) || "I would like help with my project.";

    try {
      const handoff = await createSupportHandoff({history: messages, userProfile: profile, customerContext});
      setMessages((current) => [...current, {
        role: "assistant",
        content: "Your conversation is ready for the Support Team. The agent can continue from this ticket and will ask only for missing details.",
        mode: "Support Team",
        chatId: handoff?.chatId || chatId,
        ticketId: handoff?.ticketId || handoff?.handoffReference || null,
        ui: {
          kind: "support_connection",
          title: "Support ticket created",
          subtitle: "Your chat history and saved customer context are attached.",
          items: ["Continue on WhatsApp", "Return here after support to confirm whether the issue was solved"],
          actions: [
            {id: "resolved", label: "My issue was solved", type: "feedback", value: "resolved"},
            {id: "not_resolved", label: "Still need help", type: "feedback", value: "not_resolved"},
          ],
        },
      }]);
      const url = buildWhatsAppUrl(profile, {
        handoffReference: handoff?.handoffReference,
        chatId: handoff?.chatId || chatId,
        ticketId: handoff?.ticketId,
      }, projectSummary);
      if (whatsappWindow) whatsappWindow.location.href = url;
      else window.location.href = url;
    } catch {
      const url = buildWhatsAppUrl(profile, {chatId}, projectSummary);
      if (whatsappWindow) whatsappWindow.location.href = url;
      else window.location.href = url;
    }
  }

  async function handleStructuredAction(action, meta = {}) {
    if (action.type === "quick_reply") {
      await submitMessage(action.value || action.label);
      return;
    }
    if (action.type === "connect_support") {
      await continueToWhatsApp();
      return;
    }

    if (action.type === "feedback" || action.type === "rating") {
      const resolved = action.id !== "not_resolved";
      const rating = action.type === "rating" ? Number(action.id.replace(/\D/g, "")) || null : null;
      try {
        await submitSupportFeedback({
          ticketId: meta.ticketId,
          resolved,
          rating,
          userProfile: profile,
        });
        setMessages((current) => [...current, {
          role: "assistant",
          content: resolved
            ? rating
              ? `Thank you for rating our Support Team ${rating} out of 5.`
              : "Thank you. Was your issue fully solved? Please rate our Support Team from 1 to 5."
            : "I’m sorry the issue is still open. Continue on the same WhatsApp ticket and our team will follow up.",
          chatId: meta.chatId || chatId,
          ticketId: meta.ticketId || null,
          ui: resolved && !rating ? {
            kind: "support_feedback",
            title: "Rate the support",
            items: ["Your rating is linked to the same support ticket."],
            actions: [1, 2, 3, 4, 5].map((value) => ({
              id: `rating_${value}`,
              label: `${value} star${value === 1 ? "" : "s"}`,
              type: "rating",
              value: String(value),
            })),
          } : null,
        }]);
      } catch {
        setError("Your feedback could not be saved. Please try again.");
      }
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

            {registrationComplete && !showHandoff && messages.map((message, index) => (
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
                {message.role === "assistant" ? (
                  <StructuredResponseCard
                    ui={message.ui}
                    chatId={message.chatId}
                    ticketId={message.ticketId}
                    onAction={handleStructuredAction}
                  />
                ) : null}
              </div>
            ))}

            {!registrationComplete ? (
              <form className="gechat__registration" onSubmit={saveRegistration}>
                <div className="gechat__registration-copy">
                  <strong>Let’s get to know you</strong>
                  <span>Share your details so our team can continue helping you here or on WhatsApp.</span>
                </div>
                <label>
                  Full name
                  <input
                    value={registration.fullName}
                    onChange={(event) => setRegistration((current) => ({ ...current, fullName: event.target.value }))}
                    placeholder="Your full name"
                    autoComplete="name"
                    required
                  />
                </label>
                <label>
                  WhatsApp number
                  <input
                    value={registration.whatsappNumber}
                    onChange={(event) => setRegistration((current) => ({ ...current, whatsappNumber: event.target.value }))}
                    placeholder="e.g. +92 300 1234567"
                    type="tel"
                    autoComplete="tel"
                    required
                  />
                </label>
                <button className="gechat__registration-save" type="submit">Save details</button>
              </form>
            ) : null}

            {registrationComplete && showHandoff ? (
              <div className="gechat__handoff">
                <div className="gechat__handoff-copy">
                  <strong>Welcome, {profile?.fullName}.</strong>
                  <span>How would you like to continue?</span>
                </div>
                <div className="gechat__handoff-actions">
                  <button className="gechat__handoff-button gechat__handoff-button--primary" type="button" onClick={() => {
                    window.localStorage.setItem(CHANNEL_STORAGE_KEY, "chat");
                    setShowHandoff(false);
                  }}>
                    Continue with this chat
                  </button>
                  <a className="gechat__handoff-button gechat__handoff-button--whatsapp" href={buildWhatsAppUrl(profile)} target="_blank" rel="noreferrer" onClick={continueToWhatsApp}>
                    Continue on WhatsApp
                  </a>
                </div>
              </div>
            ) : null}

            {sending ? (
              <div className="gechat__msg gechat__msg--bot gechat__msg--typing">
                <span className="gechat__dot" />
                <span className="gechat__dot" />
                <span className="gechat__dot" />
              </div>
            ) : null}

            {registrationComplete && !showHandoff && messages.length === INITIAL_MESSAGES.length && !sending ? (
              <div className="gechat__suggestions" aria-label="Suggested questions">
                {SUGGESTIONS.map((suggestion) => (
                  <button
                    className="gechat__chip"
                    type="button"
                    key={suggestion}
                    onClick={() => suggestion === "Talk to Support Team" ? continueToWhatsApp() : submitMessage(suggestion)}
                  >
                    {suggestion}
                  </button>
                ))}
              </div>
            ) : null}

            {registrationComplete && !showHandoff && messages.length > INITIAL_MESSAGES.length && !sending ? (
              <button className="gechat__support-cta" type="button" onClick={continueToWhatsApp}>
                <span className="gechat__support-cta-icon" aria-hidden="true">↗</span>
                <span>
                  <strong>Need a human expert?</strong>
                  <small>Talk to our Support Team on WhatsApp</small>
                </span>
              </button>
            ) : null}
          </div>

          {error ? <p className="gechat__error">{error}</p> : null}

          {registrationComplete && !showHandoff ? <form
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
              placeholder="Please describe the issue you’re facing with your project..."
              aria-label="Message"
              disabled={sending}
            />
            <button className="gechat__send" type="submit" disabled={sending || !input.trim()} aria-label="Send message">
              <span className="gechat__send-icon" aria-hidden="true">↗</span>
            </button>
          </form> : null}

          <p className="gechat__footnote">Type your message and our Support Team will review the details.</p>
        </section>
      ) : null}
    </div>
  );
}
