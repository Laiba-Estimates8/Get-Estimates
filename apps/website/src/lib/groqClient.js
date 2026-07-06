const CHAT_ENDPOINT = import.meta.env?.VITE_CHAT_API_URL || "/api/chat";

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
  "contact", "support", "help", "available", "hours", "category", "categories",
  "catalog", "catalogue", "collection", "collections",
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
  "I'm the Get Estimates customer support assistant. I can help with product categories, inspiration, room planning, estimates, delivery, and support questions. Which space, product, or service would you like help with today?";

function getQuestionLead(prompt, options) {
  const visibleOptions = options.filter(Boolean).slice(0, 4);
  if (visibleOptions.length === 0) return prompt;
  return `${prompt} ${visibleOptions.join(" | ")}`;
}

function getSupportFallbackReply(message) {
  const text = message.toLowerCase();

  if (text.includes("category") || text.includes("categories") || text.includes("collection")) {
    return `${getQuestionLead(
      "We can help with Main Gate, Room Door, Entrance Door, Railings, Safety Grills, Kitchen, Living Room, Bedroom, Home Office, Bathroom, Dining Room, Study Room, Restaurant, Gaming Room, Office, Attic, Toilet, Kitchen Wardrobes, Clothing Wardrobes, and Aluminium Panels. Which category would you like to explore first?",
      ["Living Room", "Kitchen", "Bedroom", "Main Gate"],
    )} After that, I can ask about style, measurements, and budget.`;
  }

  if (
    text.includes("estimate") ||
    text.includes("pricing") ||
    text.includes("price") ||
    text.includes("cost") ||
    text.includes("quote")
  ) {
    return `${getQuestionLead(
      "Our estimate flow is simple: first you choose a design direction, then we collect measurements and project details, then we prepare a complete estimate, and finally we help move the project toward delivery or installation. To guide you properly, what space do you want estimated first?",
      ["Living Room", "Kitchen", "Bedroom", "Whole Project"],
    )} If you already know the approximate measurements or budget, you can share that too.`;
  }

  if (
    text.includes("delivery") ||
    text.includes("return") ||
    text.includes("refund") ||
    text.includes("shipment")
  ) {
    return "I can help with delivery and order support. Are you asking about delivery timing, installation, returns, or order follow-up? If you share the product category and your city, I can guide you more clearly.";
  }

  if (
    text.includes("support") ||
    text.includes("contact") ||
    text.includes("email") ||
    text.includes("whatsapp") ||
    text.includes("call")
  ) {
    return "You can reach Get Estimates customer support through the website contact section or by emailing hello@getestimates.pk. Before I route you further, is your question about categories, design help, estimate pricing, delivery, or a live project?";
  }

  if (
    text.includes("living room") ||
    text.includes("bedroom") ||
    text.includes("kitchen") ||
    text.includes("bathroom") ||
    text.includes("home office") ||
    text.includes("design")
  ) {
    return `${getQuestionLead(
      "I can help with room planning. To get started, what space are you planning and what style do you prefer?",
      ["Modern", "Luxury", "Minimal", "Warm wood"],
    )} If you know the approximate measurements, budget range, or timeline, share those too and I will guide you step by step.`;
  }

  return "I can help with categories, inspiration, room planning, estimate steps, delivery questions, and support guidance. What would you like help with first: category selection, design ideas, estimate pricing, or delivery support?";
}

export async function sendChatMessage(history, userMessage, options = {}) {
  const { extraContext = "" } = options;

  if (!extraContext && !looksOnTopic(userMessage)) {
    return OFF_TOPIC_REPLY;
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
      return getSupportFallbackReply(userMessage);
    }

    const payload = await response.json();
    return payload?.reply?.trim() || getSupportFallbackReply(userMessage);
  } catch {
    return getSupportFallbackReply(userMessage);
  }
}
