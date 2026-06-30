const CHAT_ENDPOINT = import.meta.env.VITE_CHAT_API_URL || "/api/chat";

const ALLOWED_KEYWORDS = [
  "furniture", "sofa", "couch", "chair", "table", "bed", "mattress", "desk",
  "cabinet", "shelf", "wardrobe", "dresser", "nightstand", "lamp", "rug",
  "decor", "dekor", "cushion", "pillow", "curtain", "mirror", "vase",
  "living room", "bedroom", "dining", "office", "outdoor", "patio", "entryway",
  "kitchen", "bathroom", "kids", "vintage", "accent", "interior", "design",
  "room", "home", "house", "space", "style", "color", "colour", "material",
  "wood", "fabric", "leather", "estimate", "price", "pricing", "cost", "quote",
  "budget", "order", "delivery", "ship", "return", "refund", "warranty",
  "store", "shop", "buy", "purchase", "product", "catalog", "collection",
  "get estimates", "murad", "furnihome", "blog", "inspiration", "gallery",
  "contact", "support", "help", "available", "hours",
];

const GREETING_REGEX =
  /^\s*(hi|hii+|hey+|hello+|yo|howdy|good\s*(morning|afternoon|evening)|greetings|salam|assalam|thanks?|thank you|ok(ay)?|bye|goodbye|help)\b/i;

function looksOnTopic(message) {
  const text = message.toLowerCase();
  if (GREETING_REGEX.test(text)) return true;
  if (text.trim().length <= 3) return true;
  return ALLOWED_KEYWORDS.some((keyword) => text.includes(keyword));
}

export const OFF_TOPIC_REPLY =
  "I'm Get Estimates' furniture and home assistant, so I can only help with furniture, interior-design ideas, pricing estimates, and orders. Is there something about your space or a product I can help with?";

export async function sendChatMessage(history, userMessage, options = {}) {
  const { extraContext = "" } = options;

  if (!extraContext && !looksOnTopic(userMessage)) {
    return OFF_TOPIC_REPLY;
  }

  const trimmedHistory = history.slice(-8).map((message) => ({
    role: message.role,
    content: message.content,
  }));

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
    const payload = await response.json().catch(() => null);
    throw new Error(payload?.error || `Chat request failed (${response.status}).`);
  }

  const payload = await response.json();
  return payload?.reply?.trim() || "Sorry, I could not generate a reply just now. Please try again.";
}
