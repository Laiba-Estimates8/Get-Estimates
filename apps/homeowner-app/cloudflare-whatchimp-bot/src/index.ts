export interface Env {
  AI?: Ai;
  APP_ENV?: string;
  SUPPORT_TEAM_LABEL?: string;
  WHATCHIMP_API_TOKEN?: string;
  WHATCHIMP_ASSIGN_TEAM_MEMBER_URL?: string;
  WHATCHIMP_PHONE_NUMBER_ID?: string;
  WHATCHIMP_SEND_URL?: string;
  WHATCHIMP_SUPPORT_TEAM_MEMBER_IDS?: string;
}

type ChatRole = "user" | "assistant" | "system";

interface ChatMessage {
  role: ChatRole;
  content: string;
}

interface ChatDecision {
  mode: "AI Assistant" | "Support Team";
  reply: string;
  handoff: boolean;
  reason: string;
}

type CustomerLanguage = "english" | "urdu" | "roman_urdu";

const JSON_HEADERS = {
  "content-type": "application/json; charset=utf-8",
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET,POST,OPTIONS",
  "access-control-allow-headers": "content-type,authorization",
};

const PRICE_HANDOFF_REPLY =
  "For any price, pricing, cost, quote, rate, discount, or budget concern, please talk to our Support Team. They will review your details and share the confirmed amount.";

const SUPPORT_HANDOFF_REPLY =
  "I want to make sure you get the right help. Please talk to our Support Team so they can review your details properly.";

const WELCOME_REPLY =
  "Assalam-o-Alaikum and welcome to Get Estimates. 👋\n\nWe are happy to help you plan your home with care. I am the AI Assistant, and I can guide you about services, required details, design categories, interior designing, architecture / house maps, and estimate preparation.\n\nPlease choose what you need:\n1. Design guidance\n2. Interior designing\n3. Architecture / house maps\n4. Estimate requirements\n5. Talk to Support Team\n\nFor any price, pricing, cost, quote, rate, discount, or budget concern, our Support Team will review your details and confirm the amount.";

const PRICE_PATTERNS = [
  /\b(exact|final|confirmed|real)\s+(price|cost|rate|quote|amount)\b/i,
  /\b(price|cost|rate|quote|amount)\s+(exact|final|confirmed|real)\b/i,
  /\b(price|prices|pricing|cost|costs|rate|rates|quote|quotes|quotation|quotations|amount|amounts|budget|estimate price|estimated price)\b/i,
  /\bhow much\b/i,
  /\bkitna\b/i,
  /\b(kitni|kitne|qeemat|keemat|paisa|paise|rupees|rupay|rs|charges|kharcha|lagat|budget|andaza)\b/i,
  /(قیمت|لاگت|ریٹ|بجٹ|خرچہ|پیسے|روپے|کتنا|کتنی|کتنے|کوٹ|ڈسکاؤنٹ)/i,
  /\bdiscount\b/i,
  /\bnegotiat/i,
];

const HUMAN_PATTERNS = [
  /\bhuman\b/i,
  /\bagent\b/i,
  /\bsupport\b/i,
  /\bteam\b/i,
  /\btalk to\b/i,
  /\bcall\b/i,
  /\bwhatsapp\b/i,
  /\b(insan|banday|support team|team se|call kar|rabta|baat kar)\b/i,
  /(سپورٹ|ٹیم|انسان|رابطہ|کال|بات)/i,
];

const UNCLEAR_PATTERNS = [
  /\bnot understand\b/i,
  /\bdon'?t understand\b/i,
  /\bconfus/i,
  /\bunclear\b/i,
  /\bwrong\b/i,
  /\b(samajh|samjh|confuse|galat|clear nahi)\b/i,
  /(سمجھ|غلط|کنفیوز|واضح)/i,
];

const TOPIC_KEYWORDS = [
  "estimate",
  "measurement",
  "measurements",
  "gate",
  "door",
  "window",
  "ceiling",
  "kitchen",
  "cabinet",
  "wardrobe",
  "aluminium",
  "aluminum",
  "railing",
  "safety grill",
  "grill",
  "space designer",
  "living room",
  "bedroom",
  "bathroom",
  "office",
  "design",
  "style",
  "modern",
  "luxury",
  "minimal",
  "classic",
  "warm wood",
  "color",
  "colour",
  "support",
  "installation",
  "delivery",
  "material",
  "size",
  "width",
  "height",
  "sqft",
  "square feet",
  "map",
  "maps",
  "architecture",
  "architect",
  "ghar",
  "gahr",
  "makaan",
  "makan",
  "naqsha",
  "naksha",
  "designing",
  "andaza",
  "rahnamai",
  "guidance",
  "guide",
  "help",
  "chahiye",
  "chaiye",
  "mjhe",
  "madad",
  "kamra",
  "kitchen",
  "chhat",
  "darwaza",
  "khirki",
  "lohay",
  "lohe",
  "جگہ",
  "گھر",
  "نقشہ",
  "ڈیزائن",
  "انٹیریئر",
  "آرکیٹیکچر",
  "اندازہ",
  "رہنمائی",
  "کچن",
  "کمرہ",
  "چھت",
  "دروازہ",
  "کھڑکی",
];

function detectLanguage(message: string): CustomerLanguage {
  const text = message.toLowerCase();
  if (/[\u0600-\u06ff]/.test(message)) return "urdu";
  if (
    /\b(assalam|salam|kia|kya|kiya|mujhe|mujhy|mera|meri|mere|hum|ham|aap|ap|apka|apki|batao|batain|chahiye|chaiye|chahta|chahti|kitna|kitni|kitne|qeemat|keemat|paisa|paise|rate|naqsha|naksha|ghar|gahr|makaan|makan|kamra|chhat|darwaza|khirki|madad|rahnamai|andaza|banwana|karwana)\b/i.test(
      text,
    )
  ) {
    return "roman_urdu";
  }
  return "english";
}

function localizedReplies(language: CustomerLanguage) {
  if (language === "urdu") {
    return {
      priceHandoff:
        "قیمت، لاگت، ریٹ، کوٹ، ڈسکاؤنٹ یا بجٹ کے لیے براہِ کرم ہماری سپورٹ ٹیم سے بات کریں۔ وہ آپ کی تفصیلات دیکھ کر کنفرم رقم بتائیں گے۔",
      supportHandoff:
        "میں چاہتا ہوں کہ آپ کو درست رہنمائی ملے۔ براہِ کرم ہماری سپورٹ ٹیم سے بات کریں تاکہ وہ آپ کی تفصیلات اچھی طرح دیکھ سکیں۔",
      humanHandoff:
        "جی ضرور۔ براہِ کرم سپورٹ ٹیم سے بات کریں، وہ آپ کی درخواست خود دیکھ کر رہنمائی کریں گے۔",
      welcome:
        "السلام علیکم، Get Estimates میں خوش آمدید۔\n\nمیں AI Assistant ہوں۔ میں آپ کو سروسز، مطلوبہ تفصیلات، ڈیزائن کیٹیگریز، انٹیریئر ڈیزائننگ، آرکیٹیکچر / گھر کے نقشے، اور ایسٹیمیٹ کی تیاری کے بارے میں رہنمائی دے سکتا ہوں۔\n\nبراہِ کرم بتائیں آپ کو کس چیز میں مدد چاہیے:\n1. ڈیزائن رہنمائی\n2. انٹیریئر ڈیزائننگ\n3. آرکیٹیکچر / گھر کے نقشے\n4. ایسٹیمیٹ کی ضروریات\n5. سپورٹ ٹیم سے بات\n\nقیمت، لاگت، کوٹ، ریٹ، ڈسکاؤنٹ یا بجٹ کے لیے ہماری سپورٹ ٹیم کنفرم رقم بتائے گی۔",
      measurement:
        "براہِ کرم کیٹیگری، width، height، material preference، city اور design reference شیئر کریں۔ میں details organize کر دوں گا، اور اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      kitchen:
        "Kitchen cabinets کے لیے براہِ کرم kitchen size، cabinet layout، material preference، hardware preference اور city شیئر کریں۔ میں checklist guide کر دوں گا؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      ceiling:
        "Ceiling work کے لیے room size، ceiling type، lighting requirement، design reference اور city شیئر کریں۔ میں estimate steps guide کر دوں گا؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      room:
        "میں اس space کی planning میں مدد کر سکتا ہوں۔ براہِ کرم اپنا preferred style بتائیں: Modern، Luxury، Minimal، Classic یا Warm wood۔ اگر room size، city، timeline یا reference image ہے تو وہ بھی شیئر کریں؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      style:
        "بہت اچھا choice ہے۔ براہِ کرم بتائیں یہ style کس space/category کے لیے چاہیے، جیسے ceiling، kitchen cabinets، wardrobe، gate، door، safety grill یا room design۔ Measurements، city اور reference image بھی شیئر کر سکتے ہیں؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      fabrication:
        "براہِ کرم width، height، material، design reference، finish اور city شیئر کریں۔ میں request prepare کرنے میں مدد کروں گا، اور confirmed price سپورٹ ٹیم دے گی۔",
      onTopic:
        "میں آپ کی project details collect کرنے اور estimate process سمجھانے میں مدد کر سکتا ہوں۔ براہِ کرم category، measurements، material preference، design reference، city اور timeline شیئر کریں۔ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
    };
  }

  if (language === "roman_urdu") {
    return {
      priceHandoff:
        "Price, cost, rate, quote, discount ya budget ke liye please hamari Support Team se baat karein. Woh aapki details review karke confirmed amount share karegi.",
      supportHandoff:
        "Main chahta hoon ke aapko sahi help mile. Please hamari Support Team se baat karein taake woh aapki details properly review kar sakein.",
      humanHandoff:
        "Bilkul. Please Support Team se baat karein, woh aapki request personally review karke guide karenge.",
      welcome:
        "Assalam-o-Alaikum aur Get Estimates mein welcome.\n\nMain AI Assistant hoon. Main aapko services, required details, design categories, interior designing, architecture / house maps, aur estimate preparation ke baare mein guide kar sakta hoon.\n\nPlease batayein aapko kis cheez mein help chahiye:\n1. Design guidance\n2. Interior designing\n3. Architecture / house maps\n4. Estimate requirements\n5. Support Team se baat\n\nPrice, cost, quote, rate, discount ya budget ke liye hamari Support Team confirmed amount share karegi.",
      measurement:
        "Please category, width, height, material preference, city aur design reference share karein. Main details organize kar dunga, aur real price Support Team confirm karegi.",
      kitchen:
        "Kitchen cabinets ke liye please kitchen size, cabinet layout, material preference, hardware preference aur city share karein. Main checklist guide kar dunga; real price Support Team confirm karegi.",
      ceiling:
        "Ceiling work ke liye room size, ceiling type, lighting requirement, design reference aur city share karein. Main estimate steps guide kar dunga; real price Support Team confirm karegi.",
      room:
        "Main aapko space planning, layout direction, style selection aur estimate-ready details prepare karne mein professionally guide kar sakta hoon. Please space type, measurements, city, preferred style, material/finish aur koi reference image share karein. Inspiration Gallery se reference dekh kar direction choose kar sakte hain; real price Support Team confirm karegi.",
      style:
        "Great choice. Main aapko Inspiration Gallery ke reference ke hisaab se style direction, material feel, color mood aur required measurements organize karne mein help karunga. Please batayein ye design kis category/space ke liye chahiye, jaise ceiling, kitchen, wardrobe, room design, architecture/house map, gate, door ya safety grill. Real price Support Team confirm karegi.",
      fabrication:
        "Please width, height, material, design reference, finish aur city share karein. Main request prepare karne mein help karunga, aur confirmed price Support Team degi.",
      onTopic:
        "Main aapko design guidance, interior planning, architecture/house maps aur estimate requirements professionally organize karne mein help kar sakta hoon. Please category, measurements, material/finish preference, city, timeline aur Inspiration Gallery reference share karein. Real price Support Team confirm karegi.",
    };
  }

  return {
    priceHandoff: PRICE_HANDOFF_REPLY,
    supportHandoff: SUPPORT_HANDOFF_REPLY,
    humanHandoff:
      "Sure. Please talk to our Support Team so they can review your request and guide you personally.",
    welcome: WELCOME_REPLY,
    measurement:
      "Please share the category, width, height, material preference, city, and any design reference. I can help organize these details, and the Support Team will confirm the real price.",
    kitchen:
      "For kitchen cabinets, please share your kitchen size, cabinet layout, material preference, hardware preference, and city. I can guide the checklist; the Support Team will confirm the real price.",
    ceiling:
      "For ceiling work, please share room size, ceiling type, lighting needs, design reference, and city. I can guide the estimate steps; the Support Team will confirm the real price.",
    room:
      "I can professionally guide the space planning, layout direction, style selection, and estimate-ready details. Please share the space type, measurements, city, preferred style, material/finish, and any reference image. You can use the Inspiration Gallery reference for visual direction; the Support Team will confirm the real price.",
    style:
      "Great choice. I can guide the style direction, material feel, color mood, and required measurements using an Inspiration Gallery reference. Please share which space/category this is for, such as ceiling, kitchen, wardrobe, room design, architecture / house map, gate, door, or safety grill. The Support Team will confirm the real price.",
    fabrication:
      "Please share width, height, material, design reference, finish, and city. I can help prepare the request, and the Support Team will give the confirmed price.",
    onTopic:
      "I can professionally guide you with design direction, interior planning, architecture / house maps, and estimate requirements. Please share the category, measurements, material/finish preference, city, timeline, and an Inspiration Gallery reference if you like. The Support Team will confirm the real price.",
  };
}

function jsonResponse(body: unknown, init: ResponseInit = {}) {
  const headers = new Headers(init.headers);
  for (const [key, value] of Object.entries(JSON_HEADERS)) {
    headers.set(key, value);
  }

  return new Response(JSON.stringify(body), {
    ...init,
    headers,
  });
}

function normalizeText(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function includesPattern(message: string, patterns: RegExp[]) {
  return patterns.some((pattern) => pattern.test(message));
}

function withFirstTimeWelcome(reply: string, message = ""): string {
  const welcomeReply = getWelcomeReplyForMessage(message);
  const trimmedReply = reply.trim();
  if (!trimmedReply || trimmedReply === welcomeReply) return welcomeReply;
  return `${welcomeReply}\n\n${trimmedReply}`;
}

function getWelcomeReplyForMessage(message: string): string {
  return localizedReplies(detectLanguage(message)).welcome;
}

function isGreeting(message: string) {
  return /^(hi|hello|hey|salam|assalam|help|thanks?|thank you|ok|okay|aoa|asalam|اسلام|السلام|سلام|مدد)\b/i.test(
    message.trim(),
  );
}

function isOnTopic(message: string) {
  const text = message.toLowerCase();
  return TOPIC_KEYWORDS.some((keyword) => text.includes(keyword));
}

function getFallbackGuidance(message: string): string {
  const text = message.toLowerCase();
  const replies = localizedReplies(detectLanguage(message));

  if (isGreeting(text)) return replies.welcome;

  if (
    text.includes("measurement") ||
    text.includes("size") ||
    text.includes("sqft") ||
    text.includes("nap") ||
    text.includes("measurement") ||
    /ناپ|سائز|فٹ|پیمائش/.test(message)
  ) {
    return replies.measurement;
  }

  if (
    text.includes("kitchen") ||
    text.includes("cabinet") ||
    text.includes("kitchen cabinet") ||
    /کچن|کیبنٹ/.test(message)
  ) {
    return replies.kitchen;
  }

  if (text.includes("ceiling") || text.includes("chhat") || /چھت|سیلنگ/.test(message)) {
    return replies.ceiling;
  }

  if (
    text.includes("living room") ||
    text.includes("bedroom") ||
    text.includes("bathroom") ||
    text.includes("dining") ||
    text.includes("office") ||
    text.includes("room design")
    || text.includes("kamra")
    || /کمرہ|روم|بیڈروم|لیونگ روم/.test(message)
  ) {
    return replies.room;
  }

  if (
    text.includes("modern") ||
    text.includes("luxury") ||
    text.includes("minimal") ||
    text.includes("classic") ||
    text.includes("warm wood") ||
    text.includes("style")
    || text.includes("andaaz")
    || text.includes("design")
    || /انداز|اسٹائل|ڈیزائن/.test(message)
  ) {
    return replies.style;
  }

  if (
    text.includes("gate") ||
    text.includes("door") ||
    text.includes("grill") ||
    text.includes("darwaza") ||
    text.includes("khirki") ||
    /گیٹ|دروازہ|گرل|کھڑکی/.test(message)
  ) {
    return replies.fabrication;
  }

  if (isOnTopic(text)) {
    return replies.onTopic;
  }

  return replies.supportHandoff;
}

async function getAiGuidance(
  message: string,
  env: Env,
  extraContext = "",
): Promise<string | null> {
  if (!env.AI) return null;
  const language = detectLanguage(message);
  const languageInstruction =
    language === "urdu"
      ? "Reply in Urdu script because the customer used Urdu."
      : language === "roman_urdu"
        ? "Reply in Roman Urdu because the customer used Roman Urdu."
        : "Reply in English because the customer used English.";

  const prompt = [
    "You are the Get Estimates AI Assistant.",
    "You support homeowners with project estimate preparation.",
    "Never give exact, final, confirmed, or real prices.",
    "Never give price ranges, budget ranges, rates, package prices, or market estimates.",
    "If any price, quote, rate, discount, cost, or budget is requested, say the Support Team will confirm.",
    "When Inspiration Gallery context is supplied, use it only as a visual/style reference and do not invent pricing.",
    languageInstruction,
    "Ask for category, measurements, material, city, design reference, and timeline when useful.",
    extraContext ? `Website context:\n${extraContext}` : "",
    `Customer message: ${message}`,
  ]
    .filter(Boolean)
    .join("\n");

  try {
    const result = await env.AI.run("@cf/meta/llama-3.1-8b-instruct", {
      messages: [
        {
          role: "system",
          content:
            "Follow Get Estimates policy. AI Assistant gives support and guidance only. Support Team gives real prices. Always reply in the same language/script the customer used. If a gallery reference is provided, mention it briefly as visual inspiration.",
        },
        { role: "user", content: prompt },
      ],
      max_tokens: 220,
    });

    const response = result as { response?: string };
    return normalizeText(response.response) || null;
  } catch {
    return null;
  }
}

async function decideReply(
  message: string,
  env: Env,
  extraContext = "",
): Promise<ChatDecision> {
  const trimmed = message.trim();
  const replies = localizedReplies(detectLanguage(trimmed));

  if (!trimmed) {
    return {
      mode: "Support Team",
      reply: replies.supportHandoff,
      handoff: true,
      reason: "empty_message",
    };
  }

  if (includesPattern(trimmed, PRICE_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.priceHandoff,
      handoff: true,
      reason: "real_price_requested",
    };
  }

  if (includesPattern(trimmed, HUMAN_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.humanHandoff,
      handoff: true,
      reason: "human_requested",
    };
  }

  if (includesPattern(trimmed, UNCLEAR_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.supportHandoff,
      handoff: true,
      reason: "understanding_failed",
    };
  }

  if (isGreeting(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: replies.welcome,
      handoff: false,
      reason: "greeting",
    };
  }

  if (!isGreeting(trimmed) && !isOnTopic(trimmed)) {
    return {
      mode: "Support Team",
      reply: replies.supportHandoff,
      handoff: true,
      reason: "off_topic_or_low_confidence",
    };
  }

  const aiReply = await getAiGuidance(trimmed, env, extraContext);

  return {
    mode: "AI Assistant",
    reply: aiReply ?? getFallbackGuidance(trimmed),
    handoff: false,
    reason: aiReply ? "workers_ai" : "deterministic_guidance",
  };
}

function pickFirstString(payload: Record<string, unknown>, keys: string[]): string {
  for (const key of keys) {
    const value = payload[key];
    if (typeof value === "string" && value.trim()) return value.trim();
  }
  return "";
}

function pickFirstStringDeep(
  payload: unknown,
  keys: string[],
  maxDepth = 5,
  seen = new Set<unknown>(),
): string {
  if (!payload || typeof payload !== "object" || maxDepth < 0 || seen.has(payload)) {
    return "";
  }

  seen.add(payload);
  const record = payload as Record<string, unknown>;
  const direct = pickFirstString(record, keys);
  if (direct) return direct;

  for (const value of Object.values(record)) {
    if (Array.isArray(value)) {
      for (const item of value.slice(0, 10)) {
        const nested = pickFirstStringDeep(item, keys, maxDepth - 1, seen);
        if (nested) return nested;
      }
      continue;
    }

    const nested = pickFirstStringDeep(value, keys, maxDepth - 1, seen);
    if (nested) return nested;
  }

  return "";
}

function derivePhoneFromSubscriberId(subscriberId: string): string {
  const firstSegment = subscriberId.split("-")[0]?.trim() ?? "";
  const digits = firstSegment.replace(/\D/g, "");
  return digits.length >= 10 ? digits : "";
}

function normalizeCustomerPhone(value: string): string {
  return derivePhoneFromSubscriberId(value) || value.replace(/\D/g, "");
}

function extractWebhookMessage(payload: unknown) {
  const record = (payload ?? {}) as Record<string, unknown>;
  const nestedMessage =
    typeof record.message === "object" && record.message !== null
      ? (record.message as Record<string, unknown>)
      : {};
  const subscriber =
    typeof record.subscriber === "object" && record.subscriber !== null
      ? (record.subscriber as Record<string, unknown>)
      : {};

  const text =
    pickFirstString(record, [
      "text",
      "body",
      "message",
      "messageText",
      "message_body",
      "message_text",
      "content",
      "last_message",
      "lastMessage",
    ]) ||
    pickFirstString(nestedMessage, [
      "text",
      "body",
      "messageText",
      "message_text",
      "message_body",
      "content",
    ]) ||
    pickFirstStringDeep(payload, [
      "text",
      "body",
      "messageText",
      "message_text",
      "message_body",
      "content",
      "last_message",
      "lastMessage",
    ]);

  const rawPhone =
    pickFirstString(record, [
      "phone",
      "phone_number",
      "phoneNumber",
      "mobile",
      "mobile_number",
      "mobileNumber",
      "wa_id",
      "whatsapp",
      "from",
      "from_phone",
      "subscriber_phone",
      "subscriber_id",
      "subscriberId",
      "recipient",
      "recipient_phone",
    ]) ||
    pickFirstString(nestedMessage, [
      "from",
      "phone",
      "phone_number",
      "phoneNumber",
      "mobile",
      "mobile_number",
      "wa_id",
    ]) ||
    pickFirstString(subscriber, [
      "phone",
      "phone_number",
      "phoneNumber",
      "mobile",
      "mobile_number",
      "mobileNumber",
      "whatsapp",
      "wa_id",
      "subscriber_id",
      "subscriberId",
    ]) ||
    pickFirstStringDeep(payload, [
      "phone",
      "phone_number",
      "phoneNumber",
      "mobile",
      "mobile_number",
      "mobileNumber",
      "wa_id",
      "whatsapp",
      "from",
      "from_phone",
      "subscriber_phone",
      "subscriber_id",
      "subscriberId",
      "recipient_phone",
    ]);

  const subscriberId =
    pickFirstString(record, ["subscriberId", "subscriber_id", "contactId"]) ||
    pickFirstString(subscriber, ["id", "subscriberId", "subscriber_id"]) ||
    pickFirstStringDeep(payload, [
      "subscriberId",
      "subscriber_id",
      "contactId",
      "contact_id",
      "subscriber_id",
    ]);

  const phone = rawPhone || derivePhoneFromSubscriberId(subscriberId);

  return { text, phone, subscriberId };
}

async function sendWhatChimpReply(
  env: Env,
  target: { phone: string; subscriberId: string },
  decision: ChatDecision,
) {
  if (!env.WHATCHIMP_API_TOKEN || !env.WHATCHIMP_SEND_URL) {
    return { sent: false, skipped: "missing_whatchimp_config" };
  }

  if (!target.phone) {
    return { sent: false, skipped: "missing_customer_phone" };
  }

  if (!env.WHATCHIMP_PHONE_NUMBER_ID) {
    return { sent: false, skipped: "missing_phone_number_id" };
  }

  const body = new URLSearchParams({
    apiToken: env.WHATCHIMP_API_TOKEN,
    phone_number_id: env.WHATCHIMP_PHONE_NUMBER_ID,
    phone_number: normalizeCustomerPhone(target.phone),
    message: decision.reply,
  });

  const response = await fetch(env.WHATCHIMP_SEND_URL, {
    method: "POST",
    headers: {
      "content-type": "application/x-www-form-urlencoded",
    },
    body,
  });
  const responseText = await response.text().catch(() => "");
  let whatChimpStatus = "";
  let whatChimpMessage = "";
  try {
    const parsed = JSON.parse(responseText) as {
      status?: unknown;
      message?: unknown;
    };
    whatChimpStatus = String(parsed.status ?? "");
    whatChimpMessage = String(parsed.message ?? "");
  } catch {
    whatChimpStatus = "";
    whatChimpMessage = responseText;
  }

  return {
    sent: response.ok && whatChimpStatus !== "0",
    status: response.status,
    whatChimpStatus,
    whatChimpMessage,
    response: responseText.slice(0, 500),
  };
}

async function assignWhatChimpSupportTeam(
  env: Env,
  target: { phone: string; subscriberId: string },
  decision: ChatDecision,
) {
  if (!decision.handoff) {
    return { assigned: false, skipped: "not_handoff" };
  }

  if (!env.WHATCHIMP_API_TOKEN || !env.WHATCHIMP_PHONE_NUMBER_ID) {
    return { assigned: false, skipped: "missing_whatchimp_config" };
  }

  const supportTeamMemberIds = (env.WHATCHIMP_SUPPORT_TEAM_MEMBER_IDS ?? "")
    .split(",")
    .map((id) => id.trim())
    .filter(Boolean);

  if (supportTeamMemberIds.length === 0) {
    return { assigned: false, skipped: "missing_support_team_member_ids" };
  }

  if (!target.phone) {
    return { assigned: false, skipped: "missing_customer_phone" };
  }

  const endpoint =
    env.WHATCHIMP_ASSIGN_TEAM_MEMBER_URL ??
    "https://app.whatchimp.com/api/v1/whatsapp/subscriber/chat/assign-to-team-member";

  const results = await Promise.all(
    supportTeamMemberIds.map(async (teamMemberId) => {
      const body = new URLSearchParams({
        apiToken: env.WHATCHIMP_API_TOKEN!,
        phone_number_id: env.WHATCHIMP_PHONE_NUMBER_ID!,
        phone_number: normalizeCustomerPhone(target.phone),
        team_member_id: teamMemberId,
      });

      const response = await fetch(endpoint, {
        method: "POST",
        headers: {
          "content-type": "application/x-www-form-urlencoded",
        },
        body,
      });
      const responseText = await response.text().catch(() => "");

      return {
        teamMemberId,
        assigned: response.ok,
        status: response.status,
        response: responseText.slice(0, 500),
      };
    }),
  );

  return {
    assigned: results.some((result) => result.assigned),
    results,
  };
}

async function isFirstWhatChimpContact(target: {
  phone: string;
  subscriberId: string;
}) {
  const contactKey = (target.subscriberId || target.phone).replace(/[^\w-]/g, "");
  if (!contactKey) return false;

  const cache = caches.default;
  const cacheKey = new Request(
    `https://get-estimates-whatchimp-bot.local/seen/${contactKey}`,
  );
  const seen = await cache.match(cacheKey);
  if (seen) return false;

  await cache.put(
    cacheKey,
    new Response("seen", {
      headers: {
        "cache-control": "public, max-age=2592000",
      },
    }),
  );
  return true;
}

async function handleWhatChimpWebhook(request: Request, env: Env) {
  const payload = await request.json().catch(() => null);
  const incoming = extractWebhookMessage(payload);
  const decision = await decideReply(incoming.text, env);
  const firstContact = await isFirstWhatChimpContact(incoming);
  if (firstContact) {
    decision.reply = withFirstTimeWelcome(decision.reply, incoming.text);
    decision.reason = `first_contact_${decision.reason}`;
  }
  const assignment = await assignWhatChimpSupportTeam(env, incoming, decision);
  const delivery = await sendWhatChimpReply(env, incoming, decision);

  console.log(
    JSON.stringify({
      event: "whatchimp_webhook_processed",
      hasText: Boolean(incoming.text),
      hasPhone: Boolean(incoming.phone),
      hasSubscriberId: Boolean(incoming.subscriberId),
      mode: decision.mode,
      handoff: decision.handoff,
      reason: decision.reason,
      firstContact,
      assignment,
      delivery,
    }),
  );

  return jsonResponse({
    ok: true,
    mode: decision.mode,
    handoff: decision.handoff,
    reason: decision.reason,
    reply: decision.reply,
    firstContact,
    assignment,
    delivery,
  });
}

async function handleChatApi(request: Request, env: Env) {
  const payload = (await request.json().catch(() => ({}))) as {
    userMessage?: unknown;
    message?: unknown;
    history?: ChatMessage[];
    extraContext?: unknown;
  };
  const message = normalizeText(payload.userMessage) || normalizeText(payload.message);
  const extraContext = normalizeText(payload.extraContext);
  const decision = await decideReply(message, env, extraContext);
  const firstContact =
    !Array.isArray(payload.history) || payload.history.length === 0;
  if (firstContact) {
    decision.reply = withFirstTimeWelcome(decision.reply, message);
    decision.reason = `first_contact_${decision.reason}`;
  }

  return jsonResponse({
    reply: decision.reply,
    mode: decision.mode,
    handoff: decision.handoff,
    reason: decision.reason,
    firstContact,
  });
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, {
        headers: {
          "access-control-allow-origin": "*",
          "access-control-allow-methods": "GET,POST,OPTIONS",
          "access-control-allow-headers": "content-type,authorization",
        },
      });
    }

    if (url.pathname === "/health") {
      return jsonResponse({ ok: true, service: "get-estimates-whatchimp-bot" });
    }

    if (url.pathname === "/whatchimp/webhook" && request.method === "POST") {
      return handleWhatChimpWebhook(request, env);
    }

    if (url.pathname === "/api/chat" && request.method === "POST") {
      return handleChatApi(request, env);
    }

    return jsonResponse(
      {
        ok: false,
        error: "not_found",
        routes: ["/health", "/api/chat", "/whatchimp/webhook"],
      },
      { status: 404 },
    );
  },
};
