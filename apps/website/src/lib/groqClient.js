import {
  buildDesignReference,
  isDesignReferenceRequest,
} from "./designEstimate";

const CHAT_ENDPOINT =
  import.meta.env?.VITE_CHAT_API_URL ||
  "https://get-estimates-whatchimp-bot.laiba-getestimates-pk.workers.dev/api/chat";

const SUPPORT_FALLBACK_REPLY =
  "I want to make sure you get the right help. Please talk to our Support Team so they can review your details properly.\n\nSupport Team WhatsApp: https://wa.me/923111780222";

function normalizeReplyResult(content, design = null) {
  return {
    content: content || SUPPORT_FALLBACK_REPLY,
    design,
  };
}

export async function sendChatMessage(history, userMessage, options = {}) {
  let designReference = null;
  let extraContext = options.extraContext || "";

  if (isDesignReferenceRequest(userMessage)) {
    designReference = await buildDesignReference(userMessage);
    if (designReference?.context) {
      extraContext = [extraContext, designReference.context].filter(Boolean).join("\n\n");
    }
  }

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
      return normalizeReplyResult(SUPPORT_FALLBACK_REPLY, designReference?.design);
    }

    const payload = await response.json();
    let reply = payload?.reply?.trim() || SUPPORT_FALLBACK_REPLY;

    if (designReference?.design && !payload?.handoff) {
      reply = `${reply}\n\nI have also attached a relevant Inspiration Gallery reference below for visual direction.`;
    }

    if (payload?.handoff && !reply.includes("wa.me/923111780222")) {
      reply = `${reply}\n\nSupport Team WhatsApp: https://wa.me/923111780222`;
    }

    return normalizeReplyResult(reply, designReference?.design);
  } catch {
    return normalizeReplyResult(SUPPORT_FALLBACK_REPLY, designReference?.design);
  }
}
