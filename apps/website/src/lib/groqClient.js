import {
  buildDesignReference,
  isDesignReferenceRequest,
} from "./designEstimate";

const CHAT_ENDPOINT =
  import.meta.env?.VITE_CHAT_API_URL ||
  "https://get-estimates-whatchimp-bot.laiba-getestimates-pk.workers.dev/api/chat";

const SUPPORT_FALLBACK_REPLY =
  "I want to make sure you get the right help. Please talk to our Support Team so they can review your details properly.\n\nSupport Team WhatsApp: https://wa.me/923111780222";

const SUPPORT_INTENT_REGEX =
  /\b(support|support team|human|agent|representative|talk to|whatsapp|call|contact|rabta|baat|team se|insan|banday|madad chahiye)\b/i;

const PRICE_INTENT_REGEX =
  /\b(price|prices|pricing|cost|quote|quotation|rate|rates|discount|budget|amount|charges|how much|kitna|kitni|kitne|qeemat|keemat|paisa|paise|rupay|rupees|kharcha|lagat)\b/i;

const GUIDANCE_INTENT_REGEX =
  /\b(guidance|guide|help|suggest|recommend|idea|ideas|planning|plan|interior|design|designing|architecture|house map|maps|layout|room|ceiling|kitchen|bedroom|living|style|material|finish|measurements?|rahnamai|rehnumai|mashwara|madad|chahiye|chaiye)\b/i;

const SUPPORT_CONSULTATION_REGEX =
  /\b(architecture|architect|house map|floor plan|interior|interior design|interior designing)\b/i;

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

function isRomanUrdu(message) {
  return /\b(mujhe|mjhe|mujhy|aap|ap|mera|meri|chahiye|chaiye|kia|kya|bata|batain|kitna|kitni|qeemat|keemat|rahnamai|rehnumai|madad|ghar|naksha|naqsha|kamra|baat|rabta)\b/i.test(
    message,
  );
}

function buildSupportReply(userMessage, reason = "support") {
  if (isRomanUrdu(userMessage)) {
    if (reason === "price") {
      return "Price, cost, quote, rate, discount ya budget ke liye please hamari Support Team se baat karein. Woh aapki details review karke confirmed amount share karegi.\n\nSupport Team WhatsApp: https://wa.me/923111780222";
    }
    if (reason === "consultation") {
      return "Architecture aur interior designing ke liye please hamari Support Team se baat karein. Woh aapki space, measurements, design preferences, city aur reference images review karke design consultation aur confirmed quotation share karegi.\n\nSupport Team WhatsApp: https://wa.me/923111780222";
    }
    return "Bilkul. Support Team aapki request personally review karegi aur aapko sahi guidance degi.\n\nSupport Team WhatsApp: https://wa.me/923111780222";
  }

  if (reason === "price") {
    return "For prices, quotes, rates, discounts, or budget concerns, please talk to our Support Team. They will review your details and share the confirmed amount.\n\nSupport Team WhatsApp: https://wa.me/923111780222";
  }
  if (reason === "consultation") {
    return "For architecture and interior designing, please talk to our Support Team. They will review your space, measurements, design preferences, city, and reference images, then provide the design consultation and confirmed quotation.\n\nSupport Team WhatsApp: https://wa.me/923111780222";
  }

  return "Sure. Our Support Team can review your request personally and guide you with the next step.\n\nSupport Team WhatsApp: https://wa.me/923111780222";
}

function buildGuidanceReply(userMessage, designReference) {
  const hasReference = Boolean(designReference?.design);

  if (isRomanUrdu(userMessage)) {
    return [
      "Bilkul, main aapko professionally guide kar sakta hoon.",
      "",
      "Please ye details share karein:",
      "1. Space/category: room, interior, ceiling, kitchen, wardrobe, ya house map",
      "2. Measurements: width, height, length ya area",
      "3. City/location",
      "4. Preferred style: Modern, Luxury, Minimal, Warm wood, ya Classic",
      "5. Material/finish preference",
      "6. Timeline aur koi reference image",
      "",
      hasReference
        ? "Neeche Inspiration Gallery ka reference bhi attach hai. Is se aap style direction choose kar sakte hain."
        : "Aap Inspiration Gallery se bhi reference choose kar sakte hain.",
      "",
      "Real price Support Team details review karke confirm karegi.",
    ].join("\n");
  }

  return [
    "Absolutely — I can guide you professionally.",
    "",
    "Please share these details so we can prepare the request properly:",
    "1. Space/category: room, interior, ceiling, kitchen, wardrobe, or house map",
    "2. Measurements: width, height, length, or area",
    "3. City/location",
    "4. Preferred style: Modern, Luxury, Minimal, Warm wood, or Classic",
    "5. Material/finish preference",
    "6. Timeline and any reference image",
    "",
    hasReference
      ? "I have attached a relevant Inspiration Gallery reference below for visual direction."
      : "You can also choose a reference from our Inspiration Gallery for visual direction.",
    "",
    "For real prices, the Support Team will confirm after reviewing your details.",
  ].join("\n");
}

export async function sendChatMessage(history, userMessage, options = {}) {
  let designReference = null;
  let extraContext = options.extraContext || "";
  const text = String(userMessage || "");

  if (isDesignReferenceRequest(text)) {
    designReference = await withTimeout(buildDesignReference(text), 1800);
    if (designReference?.context) {
      extraContext = [extraContext, designReference.context].filter(Boolean).join("\n\n");
    }
  }

  if (PRICE_INTENT_REGEX.test(text)) {
    return normalizeReplyResult(buildSupportReply(text, "price"), null);
  }

  if (SUPPORT_CONSULTATION_REGEX.test(text)) {
    return normalizeReplyResult(buildSupportReply(text, "consultation"), null);
  }

  if (SUPPORT_INTENT_REGEX.test(text)) {
    return normalizeReplyResult(buildSupportReply(text), null);
  }

  if (GUIDANCE_INTENT_REGEX.test(text)) {
    return normalizeReplyResult(buildGuidanceReply(text, designReference), designReference?.design);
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
