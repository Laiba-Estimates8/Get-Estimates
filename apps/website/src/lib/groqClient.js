const CHAT_ENDPOINT =
  import.meta.env?.VITE_CHAT_API_URL ||
  "https://get-estimates-whatchimp-bot.laiba-getestimates-pk.workers.dev/api/chat";

const SUPPORT_FALLBACK_REPLY =
  "I want to make sure you get the right help. Please talk to our Support Team so they can review your details properly.\n\nSupport Team WhatsApp: https://wa.me/923111780222";

export async function sendChatMessage(history, userMessage, options = {}) {
  const { extraContext = "" } = options;

  const trimmedHistory = history.slice(-8).map((message) => ({
    role: message.role,
    content: message.content,
  }));

  try {
    const response = await fetch(CHAT_ENDPOINT, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        history: trimmedHistory,
        userMessage,
        extraContext,
      }),
    });

    if (!response.ok) {
      return SUPPORT_FALLBACK_REPLY;
    }

    const payload = await response.json();
    const reply = payload?.reply?.trim() || SUPPORT_FALLBACK_REPLY;
    if (payload?.handoff) {
      return `${reply}\n\nSupport Team WhatsApp: https://wa.me/923111780222`;
    }
    return reply;
  } catch {
    return SUPPORT_FALLBACK_REPLY;
  }
}
