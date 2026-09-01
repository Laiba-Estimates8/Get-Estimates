// Keep the website support helper on the same decision engine as the app.
const PRODUCTION_CHAT_ENDPOINT =
  "https://get-estimates-whatchimp-bot.laiba-getestimates-pk.workers.dev/api/chat";

function getSupportChatEndpoint() {
  if (typeof window !== "undefined" && ["localhost", "127.0.0.1"].includes(window.location.hostname)) {
    return "/api/local-support-chat";
  }
  if (import.meta.env?.VITE_CHAT_API_URL) return import.meta.env.VITE_CHAT_API_URL;
  return PRODUCTION_CHAT_ENDPOINT;
}
const SUPPORT_HANDOFF_ENDPOINT =
  import.meta.env?.VITE_SUPPORT_CHAT_INGRESS_URL ||
  "https://supportchatingress-75jmi7fe7q-uc.a.run.app";

export function getSupportSessionId() {
  if (typeof window === "undefined") return "server";

  const storageKey = "ge_support_session_id";
  const existing = window.localStorage.getItem(storageKey);
  if (existing) return existing;

  const created = `GE-CHAT-WEB-${Date.now().toString(36).toUpperCase()}-${Math.random().toString(36).slice(2, 8).toUpperCase()}`;
  window.localStorage.setItem(storageKey, created);
  return created;
}

export async function sendSupportChatMessage({message, history = [], extraContext = "", userProfile = null, customerContext = null}) {
  const trimmed = message?.toString().trim() ?? "";
  if (!trimmed) return null;

  const profileContext = userProfile?.fullName && userProfile?.whatsappNumber
    ? `Registered customer: ${userProfile.fullName}; WhatsApp: ${userProfile.whatsappNumber}.`
    : "";

  const response = await fetch(getSupportChatEndpoint(), {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      sessionId: getSupportSessionId(),
      chatId: getSupportSessionId(),
      message: trimmed,
      userMessage: trimmed,
      pageUrl: typeof window !== "undefined" ? window.location.href : "",
      pageTitle: typeof document !== "undefined" ? document.title : "",
      extraContext: [extraContext, profileContext].filter(Boolean).join("\n"),
      userProfile,
      customerContext,
      history: history
        .slice(-12)
        .map((entry) => ({
          role: entry.role === "assistant" ? "assistant" : "user",
          content: entry.content?.toString().slice(0, 300) ?? "",
        })),
    }),
  });

  if (!response.ok) {
    const payload = await response.json().catch(() => null);
    throw new Error(payload?.error || `Support request failed (${response.status}).`);
  }

  const payload = await response.json().catch(() => null);
  return {
    ...payload,
    content: payload?.reply || payload?.content || "",
  };
}

export async function createSupportHandoff({history = [], userProfile = null, customerContext = null}) {
  const normalizedHistory = history
    .filter((entry) => entry?.content?.toString().trim())
    .map((entry) => ({
      role: entry.role === "assistant" ? "assistant" : "user",
      content: entry.content.toString().slice(0, 2000),
    }));
  const latestUserMessage = [...normalizedHistory]
    .reverse()
    .find((entry) => entry.role === "user")?.content || "Website visitor requested WhatsApp support.";

  const response = await fetch(SUPPORT_HANDOFF_ENDPOINT, {
    method: "POST",
    headers: {"Content-Type": "application/json"},
    body: JSON.stringify({
      sessionId: getSupportSessionId(),
      message: latestUserMessage,
      pageUrl: typeof window !== "undefined" ? window.location.href : "",
      pageTitle: typeof document !== "undefined" ? document.title : "",
      clientSource: "website_chat_widget",
      handoff: true,
      userProfile,
      customerContext,
      history: normalizedHistory,
    }),
  });

  if (!response.ok) {
    const payload = await response.json().catch(() => null);
    throw new Error(payload?.error || `Support handoff failed (${response.status}).`);
  }
  return response.json();
}

export async function submitSupportFeedback({ticketId, resolved, rating = null, comment = "", userProfile = null}) {
  const response = await fetch(SUPPORT_HANDOFF_ENDPOINT, {
    method: "POST",
    headers: {"Content-Type": "application/json"},
    body: JSON.stringify({
      action: "feedback",
      sessionId: getSupportSessionId(),
      ticketId,
      feedback: {resolved, rating, comment},
      userProfile,
      clientSource: "website_chat_widget",
    }),
  });

  if (!response.ok) {
    const payload = await response.json().catch(() => null);
    throw new Error(payload?.error || `Support feedback failed (${response.status}).`);
  }
  return response.json();
}
