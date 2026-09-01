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
    content: "Hi, how can I assist you today?",
  },
];

const SUGGESTIONS = ["Design guidance", "Interior designing", "House maps", "Talk to Support Team"];
const PROFILE_STORAGE_KEY = "ge_chat_profile";
const CHAT_STATE_STORAGE_KEY = "ge_chat_state_v2";
const WHATSAPP_NUMBER = import.meta.env?.VITE_WHATSAPP_NUMBER?.toString().replace(/\D/g, "") || "923111780222";
const LEGACY_UNAVAILABLE_REPLY = "Please talk to our Support Team so they can review your request.";

function SupportMessageIcon({ className = "" }) {
  return (
    <svg
      className={className}
      viewBox="0 0 24 24"
      fill="none"
      aria-hidden="true"
      focusable="false"
    >
      <path d="M5.5 18.5 3 21v-5.1A8.5 8.5 0 1 1 7.2 19H5.5Z" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
      <path d="M8 11.5h8M8 8.5h5.5" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" />
    </svg>
  );
}

function WhatsAppIcon() {
  return (
    <svg viewBox="0 0 24 24" fill="none" aria-hidden="true" focusable="false">
      <path d="M20 11.7a8 8 0 0 1-11.9 7L4 20l1.3-4A8 8 0 1 1 20 11.7Z" stroke="currentColor" strokeWidth="1.8" strokeLinejoin="round" />
      <path d="M8.2 7.7c.3-.5.7-.5 1-.5h.3c.2 0 .4.1.5.4l.9 2c.1.3.1.5-.1.7l-.7.8c-.2.2-.1.5 0 .7.7 1.3 1.7 2.3 3 3 .3.1.5.2.7 0l.9-1c.2-.2.5-.3.7-.1l1.9.9c.3.1.4.3.4.5 0 .3-.1 1.3-.8 1.9-.6.6-1.5.9-2.4.7-1.3-.2-3-.9-4.8-2.5-1.5-1.4-2.5-3-2.8-4.2-.4-1.3 0-2.5.5-3.1.2-.1.5-.2.8-.2Z" fill="currentColor" />
    </svg>
  );
}

function SendIcon() {
  return (
    <svg viewBox="0 0 24 24" fill="none" aria-hidden="true" focusable="false">
      <path
        d="m4 4 17 8-17 8 2.5-6.5L15 12l-8.5-1.5L4 4Z"
        stroke="currentColor"
        strokeWidth="1.8"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  );
}

function normalizePakistanSubscriberNumber(value) {
  let digits = value.replace(/\D/g, "");
  if (digits.startsWith("0092")) digits = digits.slice(4);
  else if (digits.startsWith("92")) digits = digits.slice(2);
  if (digits.startsWith("0")) digits = digits.slice(1);
  return digits.slice(0, 10);
}

function readStoredProfile() {
  try {
    const stored = window.localStorage.getItem(PROFILE_STORAGE_KEY);
    return stored ? JSON.parse(stored) : null;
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
        .filter((message) => !(
          message.role === "assistant" &&
          message.content === LEGACY_UNAVAILABLE_REPLY &&
          !message.chatId &&
          !message.ticketId &&
          !message.ui &&
          !message.mode
        ))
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
  const message = `Assalam-o-Alaikum Get Estimates Support Team.\n\nMy name is ${profile?.fullName || "a website visitor"}.${summaryLine}${chatLine}${ticketLine}${referenceLine}\n\nI have already discussed my requirements with Esti, the Get Estimates Design Concierge. My conversation and project context have been shared with the Support Team. Please continue from there and let me know if you need any remaining details.`;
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

function MessageContent({ content }) {
  return String(content || "")
    .split(/(\*\*[^*\n]+\*\*)/g)
    .filter(Boolean)
    .map((part, index) => {
      const isBold = part.startsWith("**") && part.endsWith("**");
      return isBold
        ? <strong key={`${index}-${part}`}>{part.slice(2, -2)}</strong>
        : part;
    });
}

function StructuredResponseCard({ ui, chatId, ticketId, onAction }) {
  const [selectedRating, setSelectedRating] = useState(null);
  const [ratingStatus, setRatingStatus] = useState("idle");
  if (!ui) return null;
  const actions = Array.isArray(ui.actions) ? ui.actions : [];
  const hasRatingActions = actions.some((action) => action.type === "rating");
  const nonRatingActions = actions.filter((action) => action.type !== "rating");
  const ratingValues = [1, 2, 3, 4, 5];

  async function submitSelectedRating() {
    if (!selectedRating || ratingStatus !== "idle") return;
    const selectedAction = {
      id: `rating_${selectedRating}`,
      label: `${selectedRating} star${selectedRating === 1 ? "" : "s"}`,
      type: "rating",
      value: String(selectedRating),
    };

    setRatingStatus("submitting");
    const submitted = await onAction(selectedAction, { chatId, ticketId });
    setRatingStatus(submitted === false ? "idle" : "submitted");
  }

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
      {hasRatingActions ? (
        <div className="gechat__rating-control">
        <div className={`gechat__response-actions${hasRatingActions ? " gechat__response-actions--rating" : ""}`}>
          {ratingValues.map((value) => (
            <button
              type="button"
              className={`gechat__rating-star${value <= selectedRating ? " gechat__rating-star--active" : ""}`}
              key={value}
              aria-label={`${value} out of 5 stars`}
              aria-pressed={value === selectedRating}
              title={`${value} out of 5 stars`}
              disabled={ratingStatus !== "idle"}
              onClick={() => setSelectedRating(value)}
            >
              <span aria-hidden="true">★</span>
            </button>
          ))}
        </div>
          <button
            type="button"
            className="gechat__rating-submit"
            disabled={!selectedRating || ratingStatus !== "idle"}
            onClick={submitSelectedRating}
          >
            {ratingStatus === "submitting"
              ? "Submitting..."
              : ratingStatus === "submitted"
                ? "Rating submitted"
                : selectedRating
                  ? `Submit ${selectedRating} star rating`
                  : "Select a rating"}
          </button>
        </div>
      ) : null}
      {nonRatingActions.length ? (
        <div className="gechat__response-actions">
          {nonRatingActions.map((action) => (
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
  const restoredProfile = readStoredProfile();
  const [open, setOpen] = useState(false);
  const [messages, setMessages] = useState(() => {
    const restoredMessages = restoredChat?.messages || [];
    const hasRestoredCustomerMessage = restoredMessages.some((message) => message.role === "user");
    return restoredMessages.length && (restoredProfile || hasRestoredCustomerMessage)
      ? restoredMessages
      : INITIAL_MESSAGES;
  });
  const [input, setInput] = useState("");
  const [sending, setSending] = useState(false);
  const [error, setError] = useState("");
  const [profile, setProfile] = useState(restoredProfile);
  const [registration, setRegistration] = useState({ fullName: "", whatsappNumber: "" });
  const [registrationComplete, setRegistrationComplete] = useState(() => Boolean(restoredProfile));
  const [showPostRegistrationActions, setShowPostRegistrationActions] = useState(false);
  const [customerContext, setCustomerContext] = useState(() => restoredChat?.customerContext || {});
  const bodyRef = useRef(null);
  const composerRef = useRef(null);
  const chatId = getSupportSessionId();
  const hasCustomerMessage = messages.some((message) => message.role === "user");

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

  async function requestSupportReply(text, historyForApi) {
    setSending(true);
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
      return true;
    } catch {
      setError("Chat is not available right now. Please try again or contact Support Team.");
      return false;
    } finally {
      setSending(false);
    }
  }

  async function submitMessage(nextInput = input) {
    const text = nextInput.trim();
    if (!text || sending) return;

    const userMessage = { role: "user", content: text };
    const historyForApi = [...messages, userMessage];
    setMessages(historyForApi);
    setInput("");
    setError("");

    if (!registrationComplete) {
      setCustomerContext((current) => ({ ...current, lastCustomerMessage: text }));
      return;
    }

    return requestSupportReply(text, historyForApi);
  }

  function saveRegistration(event) {
    event.preventDefault();
    const fullName = registration.fullName.trim();
    const subscriberNumber = normalizePakistanSubscriberNumber(registration.whatsappNumber);
    if (fullName.length < 2 || !/^\d{10}$/.test(subscriberNumber)) {
      setError("Please enter your full name and a valid WhatsApp number.");
      return;
    }

    const whatsappNumber = `+92${subscriberNumber}`;
    const nextProfile = { fullName, whatsappNumber };
    window.localStorage.setItem(PROFILE_STORAGE_KEY, JSON.stringify(nextProfile));
    setProfile(nextProfile);
    setCustomerContext((current) => ({...current, customerProfile: nextProfile}));
    setRegistrationComplete(true);
    setShowPostRegistrationActions(true);
    setError("");
  }

  async function continueWithinChat() {
    setShowPostRegistrationActions(false);
    setError("");
    const pendingMessage = customerContext.lastCustomerMessage?.trim();
    if (pendingMessage && !sending) {
      await requestSupportReply(pendingMessage, messages);
    }
    window.setTimeout(() => composerRef.current?.focus(), 0);
  }

  async function retryLastMessage() {
    const lastUserMessage = [...messages]
      .reverse()
      .find((message) => message.role === "user" && message.content?.trim());
    if (!lastUserMessage || sending) return;
    setError("");
    await requestSupportReply(lastUserMessage.content.trim(), messages);
  }

  function updateWhatsAppNumber(event) {
    const whatsappNumber = normalizePakistanSubscriberNumber(event.target.value);
    setRegistration((current) => ({ ...current, whatsappNumber }));
  }

  async function continueToWhatsApp(event) {
    event?.preventDefault?.();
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
            {id: "resolved", label: "My issue was solved", type: "feedback", value: "My support issue is resolved"},
            {id: "not_resolved", label: "Still need help", type: "feedback", value: "My support issue is not resolved"},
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
        const replied = await submitMessage(action.value || action.label);
        if (replied === false) return false;
      } catch {
        setError("Your feedback could not be saved. Please try again.");
        return false;
      }
      return true;
    }
  }

  return (
    <div className="gechat">
      <button
        type="button"
        className={`gechat__launcher${open ? " gechat__launcher--open" : ""}`}
        onClick={() => setOpen((current) => !current)}
        aria-label={open ? "Close Get Estimates support chat" : "Open Get Estimates support chat"}
        aria-expanded={open}
        aria-controls="get-estimates-chatbot"
      >
        <span className="gechat__launcher-orbit" aria-hidden="true" />
        <span className="gechat__launcher-symbol" aria-hidden="true">
          <SupportMessageIcon />
        </span>
        {!open && <span className="gechat__launcher-caption">Message Support</span>}
      </button>

      {open ? (
        <section
          className="gechat__panel"
          id="get-estimates-chatbot"
          role="dialog"
          aria-label="Chat with Esti, the Get Estimates Design Concierge"
        >
          <header className="gechat__header">
            <div className="gechat__header-avatar" aria-hidden="true">
              <SupportMessageIcon className="gechat__support-message-icon" />
            </div>
            <div className="gechat__header-info">
              <span className="gechat__eyebrow">GET ESTIMATES / SUPPORT DESK</span>
              <h2 className="gechat__header-title">Esti</h2>
              <p className="gechat__header-status">
                <span className="gechat__status-dot" /> Online support, human-confirmed prices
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
                  <span className="gechat__msg-label">ESTI / GET ESTIMATES</span>
                ) : null}
                <div
                  className={`gechat__msg gechat__msg--${
                    message.role === "user" ? "user" : "bot"
                  }`}
                >
                  <MessageContent content={message.content} />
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

            {!registrationComplete && hasCustomerMessage ? (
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
                  <span className="gechat__phone-field">
                    <span className="gechat__phone-prefix" aria-hidden="true">+92</span>
                    <input
                      value={registration.whatsappNumber}
                      onChange={updateWhatsAppNumber}
                      name="whatsappNumber"
                      placeholder="3001234567"
                      type="text"
                      inputMode="numeric"
                      pattern="[0-9]{10}"
                      maxLength={10}
                      autoComplete="tel-national"
                      aria-label="WhatsApp number after plus ninety-two"
                      required
                    />
                  </span>
                </label>
                <button className="gechat__registration-save" type="submit">Save details</button>
              </form>
            ) : null}

            {registrationComplete && showPostRegistrationActions ? (
              <div className="gechat__post-save-actions" aria-label="Choose how to continue">
                <button
                  className="gechat__post-save-button gechat__post-save-button--chat"
                  type="button"
                  onClick={continueWithinChat}
                >
                  Continue within chat
                </button>
                <button
                  className="gechat__post-save-button gechat__post-save-button--support"
                  type="button"
                  onClick={continueToWhatsApp}
                >
                  <WhatsAppIcon />
                  Talk to our Support Team
                </button>
              </div>
            ) : null}

            {sending ? (
              <div className="gechat__msg gechat__msg--bot gechat__msg--typing">
                <span className="gechat__dot" />
                <span className="gechat__dot" />
                <span className="gechat__dot" />
              </div>
            ) : null}

            {registrationComplete && messages.length === INITIAL_MESSAGES.length && !sending ? (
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

            {registrationComplete && !showPostRegistrationActions && messages.length > INITIAL_MESSAGES.length && !sending ? (
              <button className="gechat__support-cta" type="button" onClick={continueToWhatsApp}>
                <span className="gechat__support-cta-icon" aria-hidden="true"><WhatsAppIcon /></span>
                <span>
                  <strong>Need a human expert?</strong>
                  <small>Talk to our Support Team on WhatsApp</small>
                </span>
              </button>
            ) : null}
          </div>

          {error ? (
            <div className="gechat__error" role="status">
              <span>{error}</span>
              <button type="button" onClick={retryLastMessage} disabled={sending}>Retry message</button>
            </div>
          ) : null}

          {!showPostRegistrationActions && (registrationComplete || !hasCustomerMessage) ? <form
            className="gechat__inputbar"
            onSubmit={(event) => {
              event.preventDefault();
              submitMessage();
            }}
          >
            <input
              ref={composerRef}
              className="gechat__text-input"
              value={input}
              onChange={(event) => setInput(event.target.value)}
              placeholder="Type your message..."
              aria-label="Message"
              disabled={sending}
            />
            <button className="gechat__send" type="submit" disabled={sending || !input.trim()} aria-label="Send message">
              <span className="gechat__send-icon" aria-hidden="true"><SendIcon /></span>
            </button>
          </form> : null}

          <p className="gechat__footnote">
            {showPostRegistrationActions
              ? "Choose whether to continue here or connect with our Support Team on WhatsApp."
              : !registrationComplete && hasCustomerMessage
              ? "Save your details so our Support Team can continue with your message."
              : "Type your message and our Support Team will review the details."}
          </p>
        </section>
      ) : null}
    </div>
  );
}
