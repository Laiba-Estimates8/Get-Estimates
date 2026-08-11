import {
  buildDesignReference,
  isDesignReferenceRequest,
} from "./designEstimate";

// The website and homeowner app intentionally share this Worker endpoint.
const CHAT_ENDPOINT =
  import.meta.env?.VITE_CHAT_API_URL ||
  "https://get-estimates-whatchimp-bot.laiba-getestimates-pk.workers.dev/api/chat";

const SUPPORT_FALLBACK_REPLY =
  "I want to make sure you get the right help. Please talk to our Support Team so they can review your details properly.";

function normalizeReplyResult(content, design = null) {
  return {
    content: content || SUPPORT_FALLBACK_REPLY,
    design,
  };
}

function withTimeout(promise, timeoutMs, fallback = null) {
  return Promise.race([
    promise,
    new Promise((resolve) => {
      window.setTimeout(() => resolve(fallback), timeoutMs);
    }),
  ]);
}

export async function sendChatMessage(history, userMessage, options = {}) {
  let designReference = null;
  let extraContext = options.extraContext || "";
  const text = String(userMessage || "");

  // Gallery lookup enriches the shared request; it must not replace the bot.
  if (isDesignReferenceRequest(text)) {
    designReference = await withTimeout(buildDesignReference(text), 1800);
    if (designReference?.context) {
      extraContext = [extraContext, designReference.context]
        .filter(Boolean)
        .join("\n\n");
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
        userMessage: text,
        extraContext,
      }),
    });

    if (!response.ok) {
      return normalizeReplyResult(SUPPORT_FALLBACK_REPLY, designReference?.design);
    }

    const payload = await response.json();
    const reply = payload?.reply?.trim() || SUPPORT_FALLBACK_REPLY;

    return normalizeReplyResult(reply, designReference?.design);
  } catch {
    return normalizeReplyResult(SUPPORT_FALLBACK_REPLY, designReference?.design);
  }
}
