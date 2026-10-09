import {providerAccepted} from "./provider-response";

export interface Env {
  AI?: Ai;
  RATE_LIMITER?: {
    limit(options: {key: string}): Promise<{success: boolean}>;
  };
  APP_ENV?: string;
  SUPPORT_TEAM_LABEL?: string;
  WHATCHIMP_API_TOKEN?: string;
  WHATCHIMP_ASSIGN_TEAM_MEMBER_URL?: string;
  WHATCHIMP_PHONE_NUMBER_ID?: string;
  WHATCHIMP_SEND_URL?: string;
  WHATCHIMP_SUPPORT_TEAM_MEMBER_IDS?: string;
  WHATCHIMP_CONVERSATION_INGRESS_URL?: string;
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_WEB_API_KEY?: string;
  ALLOWED_ORIGINS?: string;
  CHAT_RATE_LIMIT_PER_MINUTE?: string;
  REQUIRE_DURABLE_RATE_LIMITER?: string;
  WHATCHIMP_WEBHOOK_SECRET?: string;
  WHATCHIMP_FLOW_VERSION?: string;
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

interface ChatUiAction {
  id: string;
  label: string;
  type: "quick_reply" | "connect_support" | "feedback" | "rating";
  value: string;
}

interface ChatUiCard {
  kind: "guidance" | "material_suggestions" | "support_connection" | "support_feedback";
  title: string;
  subtitle?: string;
  items: string[];
  actions: ChatUiAction[];
}

type CustomerLanguage = "english" | "urdu" | "roman_urdu";

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

const JSON_HEADERS = {
  "content-type": "application/json; charset=utf-8",
  "access-control-allow-methods": "GET,POST,OPTIONS",
  "access-control-allow-headers": "content-type,authorization",
};

const DEFAULT_FIREBASE_PROJECT_ID = "get-estimates-pk";
const DEFAULT_FIREBASE_WEB_API_KEY = "AIzaSyBX7GXW_JgTvpFjNcbnLi0OTCQGdozXJgM";
const MAX_CHAT_BODY_BYTES = 32 * 1024;
const MAX_WEBHOOK_BODY_BYTES = 256 * 1024;
const DEFAULT_CHAT_RATE_LIMIT_PER_MINUTE = 30;

function isProduction(env: Env): boolean {
  return normalizeText(env.APP_ENV).toLowerCase() === "production";
}

function requiresDurableRateLimiter(env: Env): boolean {
  const configured = normalizeText(env.REQUIRE_DURABLE_RATE_LIMITER).toLowerCase();
  if (["false", "0", "no", "off"].includes(configured)) return false;
  return isProduction(env);
}

// ---------------------------------------------------------------------------
// Gallery image fetching from Firestore REST API
// ---------------------------------------------------------------------------

/**
 * Maps the bot's internal category label to the Firestore `categoryId` used
 * in the `inspiration_gallery` collection.
 */
function mapBotCategoryToGalleryId(botCategory: string): string {
  const map: Record<string, string> = {
    main_gate:    "main_gate",
    gate:         "main_gate",
    railing:      "railings",
    railings:     "railings",
    staircase:    "staircase",
    stairs:       "staircase",
    pergola:      "architecture",
    aluminum:     "wardrobe_panels",
    aluminium:    "wardrobe_panels",
    glass:        "main_gate",
    grill:        "safety_grills",
    safety_grill: "safety_grills",
    ceiling:      "ceilings",
    kitchen:      "space_designer",
    door:         "room_door",
    entrance:     "entrance_door",
    window:       "windows",
    wardrobe:     "clothing_wardrobe",
    design:       "main_gate",
    modern:       "main_gate",
    luxury:       "main_gate",
    minimalist:   "main_gate",
    spanish:      "main_gate",
    victorian:    "main_gate",
  };
  return map[botCategory.toLowerCase()] ?? "";
}

/**
 * Extracts the most likely gallery categoryId from the user message text.
 */
function detectGalleryCategory(message: string): string {
  const text = message.toLowerCase();

  if (text.includes("main gate") || text.includes("main darwaza") || /مین گیٹ/.test(message)) return "main_gate";
  if (text.includes("railing") || text.includes("handrail") || /ریلنگ/.test(message)) return "railings";
  if (text.includes("staircase") || text.includes("stairs") || text.includes("seerhian") || /سیڑھی|زینہ/.test(message)) return "staircase";
  if (text.includes("safety grill") || text.includes("window grill") || /گرل|جالی/.test(message)) return "safety_grills";
  if (text.includes("ceiling") || text.includes("chhat") || /چھت|سیلنگ/.test(message)) return "ceilings";
  if (text.includes("kitchen") || /کچن/.test(message)) return "space_designer";
  if ((text.includes("entrance") && text.includes("door")) || /مین دروازہ/.test(message)) return "entrance_door";
  if (text.includes("room door") || text.includes("bedroom door")) return "room_door";
  if (text.includes("window") || /کھڑکی/.test(message)) return "windows";
  if (text.includes("wardrobe") || text.includes("closet") || /الماری/.test(message)) return "clothing_wardrobe";
  if (text.includes("pergola") || /پرگولا/.test(message)) return "architecture";
  if (text.includes("gate") || text.includes("darwaza") || /گیٹ|دروازہ/.test(message)) return "main_gate";
  if (text.includes("grill") || /گرل/.test(message)) return "safety_grills";
  if (text.includes("modern") || text.includes("luxury") || text.includes("minimalist") ||
      text.includes("spanish") || text.includes("victorian") || text.includes("design style")) return "main_gate";
  return "";
}

interface GalleryItem {
  imageUrl: string;
  title: string;
  categoryId: string;
}

/** Resolves Firestore gs:// URLs to public HTTPS URLs. */
function normalizeGsUrl(value: string): string {
  if (!value || !value.startsWith("gs://")) return value;
  const withoutScheme = value.slice(5);
  const slashIndex = withoutScheme.indexOf("/");
  if (slashIndex === -1) return value;
  const bucket = withoutScheme.slice(0, slashIndex);
  const objectPath = withoutScheme.slice(slashIndex + 1);
  return `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encodeURIComponent(objectPath)}?alt=media`;
}

/** Picks the best image URL from a Firestore document's fields. */
function pickImageUrl(fields: Record<string, unknown>): string {
  const keys = ["mainViewUrl", "main_view", "mainImageUrl", "primaryImageUrl",
    "imageCode", "imageUrl", "photoUrl", "thumbnailUrl", "url", "image", "src", "previewUrl"];
  for (const key of keys) {
    const val = (fields[key] as { stringValue?: string } | undefined)?.stringValue?.trim();
    if (val) return normalizeGsUrl(val);
  }
  // Also check imageUrls array
  const imageUrls = (fields.imageUrls as { arrayValue?: { values?: Array<{ stringValue?: string }> } } | undefined)
    ?.arrayValue?.values;
  if (imageUrls?.length) {
    const first = imageUrls[0]?.stringValue?.trim();
    if (first) return normalizeGsUrl(first);
  }
  return "";
}

/**
 * Fetches up to `limit` active inspiration gallery items for the given
 * Firestore `categoryId` using the Firestore REST API.
 */
async function fetchGalleryImages(
  categoryId: string,
  env: Env,
  limit = 5,
): Promise<GalleryItem[]> {
  if (!categoryId) return [];
  try {
    const projectId = env.FIREBASE_PROJECT_ID ?? DEFAULT_FIREBASE_PROJECT_ID;
    const apiKey = env.FIREBASE_WEB_API_KEY ?? DEFAULT_FIREBASE_WEB_API_KEY;
    const fieldMasks = [
      "status", "categoryId", "subCategoryId", "category", "title", "name",
      "imageCode", "imageUrl", "photoUrl", "thumbnailUrl", "url", "image", "src",
      "previewUrl", "primaryImageUrl", "mainImageUrl", "mainViewUrl", "main_view",
      "imageUrls", "galleryImageUrls",
    ]
      .map((f) => `mask.fieldPaths=${encodeURIComponent(f)}`)
      .join("&");

    const endpoint =
      `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/inspiration_gallery` +
      `?pageSize=60&${fieldMasks}&key=${apiKey}`;

    const response = await fetch(endpoint, { signal: AbortSignal.timeout(8000) });
    if (!response.ok) return [];

    const payload = (await response.json()) as {
      documents?: Array<{ fields?: Record<string, unknown> }>;
    };

    const docs = payload.documents ?? [];
    const items: GalleryItem[] = [];

    for (const doc of docs) {
      const fields = doc.fields ?? {};
      // Filter by status
      const status = (fields.status as { stringValue?: string } | undefined)?.stringValue?.toLowerCase().trim() ?? "";
      if (status && status !== "active") continue;

      // Filter by categoryId
      const docCategoryId = (fields.categoryId as { stringValue?: string } | undefined)?.stringValue?.toLowerCase().trim() ?? "";
      const docSubCategoryId = (fields.subCategoryId as { stringValue?: string } | undefined)?.stringValue?.toLowerCase().trim() ?? "";
      const docCategory = (fields.category as { stringValue?: string } | undefined)?.stringValue?.toLowerCase().trim() ?? "";

      const normalizedTarget = categoryId.toLowerCase();
      const matchesCat =
        docCategoryId === normalizedTarget ||
        docSubCategoryId === normalizedTarget ||
        docCategory === normalizedTarget ||
        docCategoryId.includes(normalizedTarget) ||
        normalizedTarget.includes(docCategoryId);

      if (!matchesCat) continue;

      const imageUrl = pickImageUrl(fields);
      if (!imageUrl) continue;

      const title =
        (fields.title as { stringValue?: string } | undefined)?.stringValue?.trim() ||
        (fields.name as { stringValue?: string } | undefined)?.stringValue?.trim() ||
        "";

      items.push({ imageUrl, title, categoryId: docCategoryId });
      if (items.length >= limit) break;
    }

    return items;
  } catch {
    return [];
  }
}

/**
 * Appends a gallery images block to a reply message.
 * Returns the original reply unchanged when no images are found.
 */
function appendGalleryImages(reply: string, items: GalleryItem[], language: CustomerLanguage): string {
  if (!items.length) return reply;

  let header: string;
  if (language === "urdu") {
    header = "\n\n🖼️ ہماری Inspiration Gallery سے اسی کیٹیگری کے ڈیزائن:\n";
  } else if (language === "roman_urdu") {
    header = "\n\n🖼️ Hamari Inspiration Gallery se isi category ke designs:\n";
  } else {
    header = "\n\n🖼️ Real designs from our Inspiration Gallery for this category:\n";
  }

  const lines = items.map((item, i) => {
    const label = item.title ? `${i + 1}. ${item.title}` : `${i + 1}.`;
    return `${label}\n${item.imageUrl}`;
  });

  const websiteLink = language === "urdu"
    ? "\n\n🌐 مزید ڈیزائن دیکھیں: https://getestimates.pk/inspiration-gallery/"
    : language === "roman_urdu"
      ? "\n\n🌐 Mazeed designs dekhein: https://getestimates.pk/inspiration-gallery/"
      : "\n\n🌐 Browse all designs: https://getestimates.pk/inspiration-gallery/";

  return reply + header + lines.join("\n") + websiteLink;
}

const PRICE_HANDOFF_REPLY =
  "Assalam-o-Alaikum. I’m connecting you with the Get Estimates Support Team for a confirmed quotation. Your chat reference will be shared automatically, so the support agent can review this conversation and ask only for any remaining project details.";

const SUPPORT_HANDOFF_REPLY =
  "Assalam-o-Alaikum. I’m connecting you with the Get Estimates Support Team now. Your chat reference and conversation context will be shared automatically; the support agent will collect any remaining information directly from you.";

const INTERIOR_HANDOFF_REPLY =
  "Interior designing projects require a detailed consultation with our design team. Please talk to our Support Team — they will review your space, style preferences, and budget to create a personalised plan for you.";

const WELCOME_REPLY =
  "Welcome to Get Estimates! 👋\n\nI can help you with:\n💰 Price guidance (Main Gate, Railing, Staircase, Pergola & more)\n🚪 Fabrication advice\n🏗️ Material recommendations (MS Steel, GI, Aluminum, Glass, WPC)\n📐 Design styles (Modern, Minimalist, Spanish, Victorian, Luxury)\n⏱️ Project process & timelines\n📄 What drawings/documents are required\n📞 Connecting you with our Support Team for exact quotes\n\nHow can I help you today?";

// ---------------------------------------------------------------------------
// Pattern matchers
// ---------------------------------------------------------------------------

/** Confirmed monetary requests require a human-reviewed quotation. */
const PRICE_PATTERNS = [
  /\b(exact|final|confirmed|real)\s+(price|cost|rate|quote|amount)\b/i,
  /\b(price|cost|rate|quote|amount)\s+(exact|final|confirmed|real)\b/i,
  /\bhow much\b/i,
  /\b(calculate|give|tell|share|send|need|want|check)\s+(me\s+)?(a\s+)?(price|cost|rate|quote|quotation|estimate|amount)\b/i,
  /\b(estimate|quote|price|cost)\s+(me\s+)?(a|an|my|this)\b/i,
  /\b(price|cost|rate|quote|quotation|estimate)\s+(for|of)\b/i,
  /\b(price|cost|rate|quote|quotation|estimate)\??$/i,
  /(?:rs\.?|pkr|₨)\s*\d/i,
  /\b\d[\d,.]*\s*(?:rupees|rupay|pkr|rs\.?|lakh|lac|crore)(?:\b|\/)/i,
  /\b(kitna|kitni|kitne|qeemat|keemat|paisa|paise|rupees|rupay|rs|charges|kharcha|lagat|andaza)\b/i,
  /(قیمت|لاگت|ریٹ|بجٹ|خرچہ|پیسے|روپے|کتنا|کتنی|کتنے|کوٹ|ڈسکاؤنٹ)/i,
  /\bdiscount\b/i,
  /\bnegotiat/i,
];

/** Questions about how pricing works are education, not quote requests. */
const PRICE_EDUCATION_PATTERNS = [
  /\bwhat\s+(affects|changes|determines)\s+(the\s+)?(price|cost|rate)\b/i,
  /\bhow\s+(is|are)\s+(a\s+)?(price|cost|quote|quotation|estimate)\s+(calculated|prepared|worked out)\b/i,
  /\b(price|cost)\s+(factors|breakdown|difference|comparison)\b/i,
  /\bwhich\s+(material|option|design)\s+is\s+(cheaper|economical|budget-friendly)\b/i,
  /\b(cheaper|economical|budget-friendly)\s+(material|option|design)\b/i,
];

const PRICE_FIGURE_PATTERNS = [
  /(?:rs\.?|pkr|₨)\s*\d/i,
  /\d[\d,.]*\s*(?:rupees|rupay|pkr|rs\.?)(?:\b|\/)/i,
  /[$€£]\s*\d/i,
];

const SUPPORT_RESOLVED_PATTERNS = [
  /\b(my\s+)?(support\s+)?(issue|problem|request)\s+(is|was|has been)\s+(resolved|solved|fixed)\b/i,
  /\b(team|support)\s+(resolved|solved|fixed)\b/i,
  /\b(masla|issue)\s+(hal|solve|resolved)\b/i,
  /(مسئلہ|مسلا).*(حل|ٹھیک)/i,
];

const SUPPORT_NOT_RESOLVED_PATTERNS = [
  /\b(my\s+)?(support\s+)?(issue|problem|request)\s+(is|was)\s+not\s+(resolved|solved|fixed)\b/i,
  /\bnot\s+(resolved|solved|fixed)\b/i,
  /\b(masla|issue)\s+(hal\s+nahi|solve\s+nahi)\b/i,
  /(مسئلہ|مسلا).*(حل نہیں|ٹھیک نہیں)/i,
];

const SUPPORT_RATING_PATTERN = /\b(?:rate|rating)\s*(?:support\s*)?[:=-]?\s*([1-5])\b/i;

/** Human/support handoff requests. */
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

/** Interior designing → always Support Team. */
const INTERIOR_PATTERNS = [
  /\binterior\b/i,
  /\binterior\s+design(ing|er)?\b/i,
  /\bspace\s+design(ing)?\b/i,
  /\bhome\s+interior\b/i,
  /\binterior\s+decor\b/i,
  /\binterior\s+plan\b/i,
  /\binterior\s+work\b/i,
  /\binterior\s+finish\b/i,
  /\b(انٹیریئر|اندرونی ڈیزائن)\b/i,
  /\b(interior karna|interior karwana|interior chahiye|interior design karna|ghar ka interior)\b/i,
];

/** Architecture planning and house-map requests require Support Team consultation. */
const ARCHITECTURE_PATTERNS = [
  /\barchitecture\b/i,
  /\barchitect(ural|ure)?\b/i,
  /\bhouse\s+maps?\b/i,
  /\bfloor\s+plans?\b/i,
  /\bhome\s+maps?\b/i,
  /\b(elevation|autocad|cad\s+plan)\b/i,
  /\b(naqsha|naksha)\b/i,
  /(آرکیٹیکچر|نقشہ|نقشے|منصوبہ)/i,
];

/** Commercial, complex, or negotiation triggers → always Support Team. */
const COMMERCIAL_PATTERNS = [
  /\bcommercial\b/i,
  /\bfactory\b/i,
  /\bwarehouse\b/i,
  /\bplaza\b/i,
  /\bshopping\b/i,
  /\bmall\b/i,
  /\bbulk\s+order\b/i,
  /\blarge\s+project\b/i,
  /\bcustom\s+design\b/i,
  /\binstallation\s+schedul/i,
  /\b(tijarat|dukan|bulk|factory|warehouse)\b/i,
  /(تجارت|دکان|پلازہ|فیکٹری|بلک)/i,
];

/** Confusion / misunderstanding. */
const UNCLEAR_PATTERNS = [
  /\bnot understand\b/i,
  /\bdon'?t understand\b/i,
  /\bconfus/i,
  /\bunclear\b/i,
  /\bwrong\b/i,
  /\b(samajh|samjh|confuse|galat|clear nahi)\b/i,
  /(سمجھ|غلط|کنفیوز|واضح)/i,
];

// ---------------------------------------------------------------------------
// Topic keyword banks
// ---------------------------------------------------------------------------

/** Fabrication-specific words that trigger fabrication guidance. */
const FABRICATION_KEYWORDS = [
  "gate", "main gate", "driveway gate", "entrance gate",
  "railing", "handrail", "balcony railing", "stair railing",
  "staircase", "stairs", "seerhian", "seerhi",
  "pergola", "steel pergola", "shade structure",
  "aluminum works", "aluminium works", "alum work", "alum window", "alum door",
  "glass work", "glass works", "tempered glass", "frosted glass", "tinted glass",
  "glass panel", "glass door",
  "ms steel", "gi steel", "mild steel", "galvanized steel",
  "fabrication", "fabricate", "weld", "welding",
  "grill", "safety grill", "window grill", "door grill",
  "powder coat", "powder coating", "powder coated",
  "wpc", "wood plastic composite",
  "acp", "acp panel", "aluminum composite",
  "darwaza", "main darwaza",
  "جالی", "گیٹ", "ریلنگ", "زینہ", "پرگولا", "گرل", "سیڑھی",
  "لوہے", "لوہا", "فولاد", "ایلومینیم", "شیشہ", "پاؤڈر کوٹ",
];

/** Material-specific words. */
const MATERIAL_KEYWORDS = [
  "ms steel", "gi steel", "mild steel", "galvanized steel",
  "stainless steel", "ss 304", "ss 316", "stainless",
  "powder coat", "powder coating",
  "wood finish", "wooden finish", "walnut", "oak",
  "aluminum", "aluminium",
  "glass type", "tempered glass", "frosted glass", "tinted glass",
  "wpc", "wood plastic",
  "acp panel", "acp",
  "material choice", "material recommendation",
  "material used", "materials used", "type of material", "types of material",
  "which materials", "what materials", "material for",
  "konsa material", "kaunsa material", "best material",
  "کونسا مٹیریل", "مٹیریل", "اسٹیل", "شیشہ کی قسم",
];

/** Process / how-to / ordering keywords. */
const PROCESS_KEYWORDS = [
  "how to order", "how do i order", "how can i order", "place order",
  "place an order", "ordering process", "order process", "how to place",
  "drawing", "drawings required", "autocad", "cad file", "elevation",
  "site measurement", "measurement visit", "measurement process",
  "design approval", "approval process",
  "how long", "delivery time", "manufacturing time", "production time",
  "installation process", "how is it installed",
  "payment schedule", "advance payment", "payment terms",
  "warranty", "guarantee", "after sale",
  "procedure", "steps to", "what is the process", "process for",
  "order karna", "drawings chahiye", "drawing ki zaroorat",
  "kitna waqt lagega", "timeline kya hai",
  "کیسے آرڈر", "ڈرائنگ کی ضرورت", "ٹائم لائن", "ادائیگی", "وارنٹی",
];

/** Design style keywords (styles only, not interior designing). */
const DESIGN_STYLE_KEYWORDS = [
  "modern design", "modern style", "modern look",
  "minimalist", "minimalist design",
  "spanish style", "spanish design",
  "victorian style", "victorian design",
  "luxury villa", "luxury design", "luxury style",
  "classic design", "classic style",
  "design style", "which design", "what style",
  "design guidance", "design advice",
  "موڈرن ڈیزائن", "منیملسٹ", "سپینش", "وکٹورین", "لگژری",
  "design kaunsa", "design chahiye", "style chahiye",
  "konsa design", "kaun sa design",
];

const FINISH_KEYWORDS = [
  "color", "colour", "finish", "powder coat", "powder coating", "paint",
  "polish", "anodized", "anodised", "wood finish", "surface finish",
];

const MAINTENANCE_KEYWORDS = [
  "maintain", "maintenance", "clean", "cleaning", "care for", "rust prevention",
  "protect from rust", "after sale",
];

const PAINT_KEYWORDS = [
  "which paint", "what paint", "paint required", "paint to use", "paint for",
  "primer", "top coat", "topcoat", "anti rust paint", "anti-rust paint",
  "enamel paint", "epoxy paint", "polyurethane paint",
];

const CONSTRUCTION_KEYWORDS = [
  "construction material", "construction materials", "what is required",
  "things required", "items required", "materials required", "what do i need",
  "hardware", "hinge", "hinges", "lock", "locks", "handle", "handles",
  "anchor", "anchors", "fastener", "fasteners", "screws", "sealant",
  "silicone", "fittings", "accessories", "site preparation", "civil work",
  "frame", "subframe", "sub-frame", "bracket", "brackets",
];

const SAFETY_KEYWORDS = [
  "safe", "safety", "load bearing", "load-bearing", "child safe", "fire safety",
  "emergency exit", "slip resistant", "slip-resistant", "tempered safety",
];

const DOCUMENT_KEYWORDS = [
  "upload", "pdf", "autocad", "cad file", "house elevation", "drawing", "sketch",
  "reference image", "design file",
];

/** General topic keywords for broad on-topic detection. */
const TOPIC_KEYWORDS = [
  "estimate", "measurement", "measurements",
  "gate", "door", "window", "ceiling", "kitchen", "cabinet", "wardrobe",
  "aluminium", "aluminum", "railing", "safety grill", "grill",
  "living room", "bedroom", "bathroom", "office",
  "design", "style", "modern", "luxury", "minimal", "classic", "warm wood",
  "color", "colour", "support", "installation", "delivery",
  "material", "size", "width", "height", "sqft", "square feet",
  "map", "maps", "architecture", "architect",
  "ghar", "gahr", "makaan", "makan", "naqsha", "naksha",
  "designing", "andaza", "rahnamai", "guidance", "guide", "help",
  "chahiye", "chaiye", "mjhe", "madad", "kamra", "chhat",
  "darwaza", "khirki", "lohay", "lohe",
  // Fabrication additions
  "main gate", "staircase", "stair", "seerhian", "pergola",
  "steel", "ms steel", "gi steel", "stainless", "ss 304", "ss 316",
  "fabrication", "fabricate", "welding", "weld",
  "powder coat", "powder coating", "wpc", "acp", "acp panel",
  "tempered glass", "frosted glass",
  // Process additions
  "how to order", "place order", "drawing", "timeline",
  "warranty", "guarantee", "payment schedule",
  // Urdu / Roman Urdu
  "جگہ", "گھر", "نقشہ", "ڈیزائن", "انٹیریئر", "آرکیٹیکچر", "اندازہ",
  "رہنمائی", "کچن", "کمرہ", "چھت", "دروازہ", "کھڑکی",
  "گیٹ", "ریلنگ", "زینہ", "پرگولا", "گرل", "سیڑھی",
  "لوہے", "لوہا", "فولاد", "ایلومینیم", "شیشہ",
];

// ---------------------------------------------------------------------------
// Language detection
// ---------------------------------------------------------------------------

function detectLanguage(message: string): CustomerLanguage {
  const text = message.toLowerCase();
  if (/[\u0600-\u06ff]/.test(message)) return "urdu";
  if (
    /\b(assalam|salam|kia|kya|kiya|mujhe|mujhy|mera|meri|mere|hum|ham|aap|ap|apka|apki|batao|batain|chahiye|chaiye|chahta|chahti|kitna|kitni|kitne|qeemat|keemat|paisa|paise|rate|naqsha|naksha|ghar|gahr|makaan|makan|kamra|chhat|darwaza|khirki|madad|rahnamai|andaza|banwana|karwana|seerhian|seerhi|lohay|lohe)\b/i.test(
      text,
    )
  ) {
    return "roman_urdu";
  }
  return "english";
}

// ---------------------------------------------------------------------------
// Localised reply sets
// ---------------------------------------------------------------------------

function localizedReplies(language: CustomerLanguage) {
  // ── URDU ──────────────────────────────────────────────────────────────────
  if (language === "urdu") {
    return {
      priceHandoff:
        "السلام علیکم۔ کنفرم قیمت کے لیے میں آپ کو Get Estimates سپورٹ ٹیم سے جوڑ رہا ہوں۔ آپ کا چیٹ ریفرنس اور گفتگو خودکار طور پر شیئر ہوگی، اور سپورٹ ایجنٹ صرف باقی ضروری معلومات آپ سے لے گا۔",
      supportHandoff:
        "برائے مہربانی کوٹیشن اور رہنمائی کے لیے ہمارے آفیشل عمل پر عمل کریں:\n\n📱 1۔ Get Estimates ایپ کھولیں یا ویب سائٹ پورٹل پر جائیں\n🔑 2۔ اکاؤنٹ سائن اپ / سائن ان کریں\n📝 3۔ پروجیکٹ تفصیلات جمع کروائیں\n📞 4۔ ہماری سپورٹ ٹیم جائزہ لے کر کنفرم رقم بتائے گی۔",
      humanHandoff:
        "السلام علیکم۔ میں آپ کو Get Estimates سپورٹ ٹیم سے جوڑ رہا ہوں۔ آپ کا چیٹ ریفرنس اور گفتگو خودکار طور پر شیئر ہوگی، اور سپورٹ ایجنٹ باقی ضروری معلومات آپ سے لے گا۔",
      interiorHandoff:
        "انٹیریئر ڈیزائننگ کے پروجیکٹس کے لیے ہماری ڈیزائن ٹیم سے تفصیلی مشاورت ضروری ہے۔ براہِ کرم ہماری سپورٹ ٹیم سے بات کریں — وہ آپ کی جگہ، ڈیزائن پسند اور بجٹ دیکھ کر آپ کے لیے ذاتی منصوبہ بنائیں گے۔",
      commercialHandoff:
        "آپ کے پروجیکٹ کو تفصیلی جائزے کی ضرورت ہے۔ میں آپ کو سپورٹ ٹیم سے جوڑتا ہوں — وہ آپ کی ضروریات، ڈرائنگ اور ٹائم لائن کو مدِّنظر رکھ کر مکمل رہنمائی کریں گے۔",
      welcome:
        "Get Estimates میں خوش آمدید! 👋\n\nمیں آپ کی مدد کر سکتا ہوں:\n💰 قیمت کی رہنمائی (مین گیٹ، ریلنگ، زینہ، پرگولا وغیرہ)\n🚪 فیبریکیشن مشورہ\n🏗️ مٹیریل سفارش (MS Steel، GI، Aluminum، Glass، WPC)\n📐 ڈیزائن اسٹائل (Modern، Minimalist، Spanish، Victorian، Luxury)\n⏱️ پروجیکٹ پروسیس اور ٹائم لائن\n📄 درکار ڈرائنگ اور دستاویزات\n📞 صحیح کوٹیشن کے لیے سپورٹ ٹیم سے رابطہ\n\nآج میں آپ کی کس چیز میں مدد کروں؟",
      measurement:
        "براہِ کرم کیٹیگری، width، height، material preference، city اور design reference شیئر کریں۔ میں details organize کر دوں گا، اور اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      kitchen:
        "Kitchen cabinets کے لیے براہِ کرم kitchen size، cabinet layout، material preference، hardware preference اور city شیئر کریں۔ میں checklist guide کر دوں گا؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      ceiling:
        "Ceiling work کے لیے room size، ceiling type، lighting requirement، design reference اور city شیئر کریں۔ میں estimate steps guide کر دوں گا؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      room:
        "میں اس space کی planning میں مدد کر سکتا ہوں۔ براہِ کرم اپنا preferred style بتائیں: Modern، Luxury، Minimal، Classic یا Warm wood۔ اگر room size، city، timeline یا reference image ہے تو وہ بھی شیئر کریں؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      style:
        "بہت اچھا choice ہے۔ براہِ کرم بتائیں یہ style کس space/category کے لیے چاہیے، جیسے gate، door، railing، staircase یا pergola۔ Measurements، city اور reference image بھی شیئر کر سکتے ہیں؛ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      fabrication:
        "براہِ کرم width، height، material preference، design reference، finish اور city شیئر کریں۔ میں آپ کی request تیار کرنے میں مدد کروں گا — confirmed price اور final quote سپورٹ ٹیم دے گی۔",
      onTopic:
        "میں آپ کی project details collect کرنے اور estimate process سمجھانے میں مدد کر سکتا ہوں۔ براہِ کرم category، measurements، material preference، design reference، city اور timeline شیئر کریں۔ اصل قیمت سپورٹ ٹیم confirm کرے گی۔",
      mainGate:
        "مین گیٹ کے لیے یہ معلومات شیئر کریں:\n\n📏 Width اور Height (فٹ میں)\n🏙️ City\n🔩 Material (MS Steel، GI Steel، Aluminum)\n🎨 Finish (Powder Coat، Polish، Paint)\n📋 Design reference یا drawing (اگر ہو)\n\nیہ تفصیلات ہماری سپورٹ ٹیم کے ساتھ شیئر کریں — وہ آپ کو confirmed quotation دیں گے۔",
      railing:
        "ریلنگ کے لیے یہ معلومات شیئر کریں:\n\n📏 کل لمبائی (RFT میں)\n📐 Height (فٹ میں)\n🏙️ City\n🔩 Material (MS Steel، SS 304، SS 316، Aluminum)\n🎨 Finish (Powder Coat، Polish)\n📋 Design reference\n\nیہ تفصیلات ہماری سپورٹ ٹیم کے ساتھ شیئر کریں — وہ آپ کو confirmed quotation دیں گے۔",
      staircase:
        "زینے / سیڑھی کے لیے یہ معلومات شیئر کریں:\n\n🔢 Steps کی تعداد\n📏 Width (فٹ میں)\n🏙️ City\n🔩 Material (MS Steel، SS 304، Wood Finish)\n🎨 Finish\n📋 Design reference یا drawing\n\nیہ تفصیلات ہماری سپورٹ ٹیم کے ساتھ شیئر کریں — وہ آپ کو confirmed quotation دیں گے۔",
      pergola:
        "Steel Pergola کے لیے یہ معلومات شیئر کریں:\n\n📏 Area (Length × Width، فٹ میں)\n🏙️ City\n🔩 Material (MS Steel، GI Steel)\n🎨 Finish (Powder Coat، Paint)\n📋 Design reference\n\nیہ تفصیلات ہماری سپورٹ ٹیم کے ساتھ شیئر کریں — وہ آپ کو confirmed quotation دیں گے۔",
      aluminumWorks:
        "Aluminum Works کے لیے یہ معلومات شیئر کریں:\n\n📏 Area یا dimensions (فٹ میں)\n🏙️ City\n🔩 Series (Regular، Heavy Duty)\n🎨 Finish (Anodized، Powder Coat)\n📋 Design reference یا drawing\n\nیہ تفصیلات ہماری سپورٹ ٹیم کے ساتھ شیئر کریں — وہ آپ کو confirmed quotation دیں گے۔",
      glassWorks:
        "Glass Works کے لیے یہ معلومات شیئر کریں:\n\n📏 Area (Length × Width، فٹ میں)\n🏙️ City\n🔩 Glass Type (Tempered، Frosted، Tinted، Clear)\n🔩 Thickness (6mm، 8mm، 10mm، 12mm)\n📋 Design reference یا drawing\n\nیہ تفصیلات ہماری سپورٹ ٹیم کے ساتھ شیئر کریں — وہ آپ کو confirmed quotation دیں گے۔",
      material:
        "Get Estimates پر دستیاب مٹیریلز:\n\n🔩 MS Steel (Mild Steel) — سب سے عام، مضبوط، powder coat کے ساتھ بہترین\n🔩 GI Steel (Galvanized) — زنگ سے محفوظ، outdoors کے لیے بہتر\n🔩 Stainless Steel 304 — semi-corrosion resistant، indoor/outdoor\n🔩 Stainless Steel 316 — marine grade، پانی کے قریب بہترین\n🔩 Aluminum — ہلکا، زنگ نہیں لگتا، windows/doors کے لیے مثالی\n🔩 Tempered Glass — مضبوط اور محفوظ\n🔩 WPC (Wood Plastic Composite) — لکڑی جیسی ظاہری شکل، weatherproof\n🔩 ACP Panel — باہری دیواروں کے لیے، lightweight\n\nکسی بھی مٹیریل کے بارے میں مزید جاننا ہو تو بتائیں!",
      process:
        "Get Estimates پر پروجیکٹ کا عمل:\n\n1️⃣ آرڈر کریں — WhatsApp یا website پر project details شیئر کریں\n2️⃣ ڈرائنگ — House elevation، AutoCAD، sketch یا photo شیئر کریں\n3️⃣ Site Measurement — ہماری ٹیم site visit کرے گی\n4️⃣ Design Approval — آپ کی منظوری کے بعد manufacturing شروع\n5️⃣ Manufacturing — 7–21 کاری دن (project size پر منحصر)\n6️⃣ Installation — ہماری ٹیم professional installation کرے گی\n7️⃣ Payment — Advance on confirmation، remaining on completion\n8️⃣ Warranty — ہر project پر warranty دی جاتی ہے\n\nDetailed timeline اور payment schedule کے لیے سپورٹ ٹیم سے بات کریں۔",
      design:
        "Get Estimates پر دستیاب ڈیزائن اسٹائلز:\n\n🏛️ Modern — صاف لائنیں، minimalist look، dark یا matte finishes\n🌿 Minimalist — سادہ، functional، کم سجاوٹ\n🏰 Spanish — curved elements، wrought iron feel، کلاسیک details\n👑 Victorian — ornate، decorative، intricate patterns\n💎 Luxury Villa — premium materials، custom design، high-end finish\n\nکسی بھی اسٹائل کے لیے reference image بھیج سکتے ہیں — اس سے سپورٹ ٹیم کو آپ کی پسند سمجھنے میں آسانی ہوگی اور quotation بھی بہتر بنے گی۔",
    };
  }

  // ── ROMAN URDU ────────────────────────────────────────────────────────────
  if (language === "roman_urdu") {
    return {
      priceHandoff:
        "Assalam-o-Alaikum. Confirmed price ke liye main aapko Get Estimates Support Team se connect kar raha hoon. Aapka chat reference aur conversation automatically share hogi; support agent sirf baqi zaroori information aapse le ga.",
      supportHandoff:
        "Sahi help aur verified quote ke liye hamare official app/portal flow ko follow karein:\n\n📱 1. Get Estimates App open karein ya website portal par jayein\n🔑 2. Account Sign Up / Sign In karein\n📝 3. Project details submit karein\n📞 4. Hamari Support Team review karke confirmed quote share karegi.",
      humanHandoff:
        "Assalam-o-Alaikum. Main aapko Get Estimates Support Team se connect kar raha hoon. Aapka chat reference aur conversation automatically share hogi; support agent baqi zaroori information aapse le ga.",
      interiorHandoff:
        "Interior designing ke liye detailed consultation zaroori hai. Please hamari Support Team se baat karein — woh aapki space, design pasand aur budget dekh ke aapke liye personalized plan banayenge.",
      commercialHandoff:
        "Aapke project ko detailed review ki zaroorat hai. Main aapko Support Team se jor raha hoon — woh aapki zarooriyat, drawings aur timeline ko madde-nazar rakh ke mukammal guidance denge.",
      welcome:
        "Get Estimates mein khush amdeed! 👋\n\nMain aapki madad kar sakta hoon:\n💰 Price guidance (Main Gate, Railing, Staircase, Pergola wagera)\n🚪 Fabrication mashwara\n🏗️ Material sifarish (MS Steel, GI, Aluminum, Glass, WPC)\n📐 Design styles (Modern, Minimalist, Spanish, Victorian, Luxury)\n⏱️ Project process aur timeline\n📄 Zaruri drawings aur documents\n📞 Exact quote ke liye Support Team se rabta\n\nAaj main aapki kya madad karun?",
      measurement:
        "Please category, width, height, material preference, city aur design reference share karein. Main details organize kar dunga, aur real price Support Team confirm karegi.",
      kitchen:
        "Kitchen cabinets ke liye please kitchen size, cabinet layout, material preference, hardware preference aur city share karein. Main checklist guide kar dunga; real price Support Team confirm karegi.",
      ceiling:
        "Ceiling work ke liye room size, ceiling type, lighting requirement, design reference aur city share karein. Main estimate steps guide kar dunga; real price Support Team confirm karegi.",
      room:
        "Main aapko space planning, layout direction, style selection aur estimate-ready details prepare karne mein professionally guide kar sakta hoon. Please space type, measurements, city, preferred style, material/finish aur koi reference image share karein. Real price Support Team confirm karegi.",
      style:
        "Great choice. Main aapko style direction, material feel, color mood aur required measurements organize karne mein help karunga. Please batayein ye design kis category/space ke liye chahiye, jaise gate, door, railing, staircase ya pergola. Real price Support Team confirm karegi.",
      fabrication:
        "Please width, height, material preference, design reference, finish aur city share karein. Main request prepare karne mein help karunga — confirmed price aur final quote Support Team degi.",
      onTopic:
        "Main aapko fabrication advice, design direction aur estimate requirements professionally organize karne mein help kar sakta hoon. Please category, measurements, material/finish preference, city aur timeline share karein. Real price Support Team confirm karegi.",
      mainGate:
        "Main Gate ke liye ye information share karein:\n\n📏 Width aur Height (feet mein)\n🏙️ City\n🔩 Material (MS Steel, GI Steel, Aluminum)\n🎨 Finish (Powder Coat, Polish, Paint)\n📋 Design reference ya drawing (agar ho)\n\nYe details hamari Support Team ke saath share karein — woh aapko confirmed quotation denge.",
      railing:
        "Railing ke liye ye information share karein:\n\n📏 Total length (RFT mein)\n📐 Height (feet mein)\n🏙️ City\n🔩 Material (MS Steel, SS 304, SS 316, Aluminum)\n🎨 Finish (Powder Coat, Polish)\n📋 Design reference\n\nYe details hamari Support Team ke saath share karein — woh aapko confirmed quotation denge.",
      staircase:
        "Staircase / seerhian ke liye ye information share karein:\n\n🔢 Steps ki tadaad\n📏 Width (feet mein)\n🏙️ City\n🔩 Material (MS Steel, SS 304, Wood Finish)\n🎨 Finish\n📋 Design reference ya drawing\n\nYe details hamari Support Team ke saath share karein — woh aapko confirmed quotation denge.",
      pergola:
        "Steel Pergola ke liye ye information share karein:\n\n📏 Area (Length × Width, feet mein)\n🏙️ City\n🔩 Material (MS Steel, GI Steel)\n🎨 Finish (Powder Coat, Paint)\n📋 Design reference\n\nYe details hamari Support Team ke saath share karein — woh aapko confirmed quotation denge.",
      aluminumWorks:
        "Aluminum Works ke liye ye information share karein:\n\n📏 Area ya dimensions (feet mein)\n🏙️ City\n🔩 Series (Regular Aluminum, Heavy Duty)\n🎨 Finish (Anodized, Powder Coat)\n📋 Design reference ya drawing\n\nYe details hamari Support Team ke saath share karein — woh aapko confirmed quotation denge.",
      glassWorks:
        "Glass Works ke liye ye information share karein:\n\n📏 Area (Length × Width, feet mein)\n🏙️ City\n🔩 Glass Type (Tempered, Frosted, Tinted, Clear)\n🔩 Thickness (6mm, 8mm, 10mm, 12mm)\n📋 Design reference ya drawing\n\nYe details hamari Support Team ke saath share karein — woh aapko confirmed quotation denge.",
      material:
        "Get Estimates par available materials:\n\n🔩 MS Steel (Mild Steel) — sabse common, mazboot, powder coat ke saath behtareen\n🔩 GI Steel (Galvanized) — zang se mehfooz, outdoors ke liye behtar\n🔩 Stainless Steel 304 — semi-corrosion resistant, indoor/outdoor\n🔩 Stainless Steel 316 — marine grade, paani ke qareeb behtareen\n🔩 Aluminum — halka, zang nahi lagta, windows/doors ke liye ideal\n🔩 Tempered Glass — mazboot aur mehfooz\n🔩 WPC (Wood Plastic Composite) — lakdi jaisi shakal, weatherproof\n🔩 ACP Panel — bahari diwaroon ke liye, lightweight\n\nKisi bhi material ke baare mein mazeed jaanna ho to batayein!",
      process:
        "Get Estimates par project ka amal:\n\n1️⃣ Order karein — WhatsApp ya website par project details share karein\n2️⃣ Drawing — House elevation, AutoCAD, sketch ya photo share karein\n3️⃣ Site Measurement — hamari team site visit karegi\n4️⃣ Design Approval — aapki manzuri ke baad manufacturing shuru\n5️⃣ Manufacturing — 7–21 working days (project size par mabni)\n6️⃣ Installation — hamari team professional installation karegi\n7️⃣ Payment — Advance on confirmation, remaining on completion\n8️⃣ Warranty — har project par warranty di jati hai\n\nDetailed timeline aur payment schedule ke liye Support Team se baat karein.",
      design:
        "Get Estimates par available design styles:\n\n🏛️ Modern — saaf lines, minimalist look, dark ya matte finishes\n🌿 Minimalist — sadha, functional, kam sajawat\n🏰 Spanish — curved elements, wrought iron feel, classic details\n👑 Victorian — ornate, decorative, intricate patterns\n💎 Luxury Villa — premium materials, custom design, high-end finish\n\nKisi bhi style ke liye reference image bhi bhej sakte hain — is se Support Team ko aapki pasand samajhne mein asani hogi aur quotation bhi behtar banega.",
    };
  }

  // ── ENGLISH (default) ─────────────────────────────────────────────────────
  return {
    priceHandoff: PRICE_HANDOFF_REPLY,
    supportHandoff: SUPPORT_HANDOFF_REPLY,
    humanHandoff:
      SUPPORT_HANDOFF_REPLY,
    interiorHandoff: INTERIOR_HANDOFF_REPLY,
    commercialHandoff:
      "Your project requires a detailed review. I'll connect you with our Support Team for an accurate quotation and design consultation.",
    welcome: WELCOME_REPLY,
    measurement:
      "Please share the category, width, height, material preference, city, and any design reference. I can help organize these details, and the Support Team will confirm the real price.",
    kitchen:
      "For kitchen cabinets, please share your kitchen size, cabinet layout, material preference, hardware preference, and city. I can guide the checklist; the Support Team will confirm the real price.",
    ceiling:
      "For ceiling work, please share room size, ceiling type, lighting needs, design reference, and city. I can guide the estimate steps; the Support Team will confirm the real price.",
    room:
      "I can guide the space planning, layout direction, and style selection. Please share the space type, measurements, city, preferred style, material/finish, and any reference image. The Support Team will confirm the real price.",
    style:
      "Great choice. Please share which space or category this style is for — such as gate, door, railing, staircase, pergola, ceiling, or kitchen. Add measurements, city, and a reference image if you have one. The Support Team will confirm the real price.",
    fabrication:
      "Please share width, height, material preference, design reference, finish, and city. I can help prepare the request, and the Support Team will give the confirmed price and final quote.",
    onTopic:
      "I can guide you with fabrication advice, design direction, and estimate requirements. Please share the category, measurements, material/finish preference, city, and timeline. The Support Team will confirm the real price.",
    mainGate:
      "For a Main Gate, please share:\n\n📏 Width and Height (in feet)\n🏙️ City\n🔩 Material (MS Steel, GI Steel, Aluminum)\n🎨 Finish (Powder Coat, Polish, Paint)\n📋 Design reference or drawing (if available)\n\nShare these details with our Support Team — they will provide your confirmed quotation.",
    railing:
      "For Railing, please share:\n\n📏 Total Length (in RFT)\n📐 Height (in feet)\n🏙️ City\n🔩 Material (MS Steel, SS 304, SS 316, Aluminum)\n🎨 Finish (Powder Coat, Polish)\n📋 Design reference\n\nShare these details with our Support Team — they will provide your confirmed quotation.",
    staircase:
      "For a Staircase, please share:\n\n🔢 Number of steps\n📏 Width (in feet)\n🏙️ City\n🔩 Material (MS Steel, SS 304, Wood Finish)\n🎨 Finish\n📋 Design reference or drawing\n\nShare these details with our Support Team — they will provide your confirmed quotation.",
    pergola:
      "For a Steel Pergola, please share:\n\n📏 Area (Length × Width, in feet)\n🏙️ City\n🔩 Material (MS Steel, GI Steel)\n🎨 Finish (Powder Coat, Paint)\n📋 Design reference\n\nShare these details with our Support Team — they will provide your confirmed quotation.",
    aluminumWorks:
      "For Aluminum Works, please share:\n\n📏 Area or dimensions (in feet)\n🏙️ City\n🔩 Series (Regular Aluminum, Heavy Duty)\n🎨 Finish (Anodized, Powder Coat)\n📋 Design reference or drawing\n\nShare these details with our Support Team — they will provide your confirmed quotation.",
    glassWorks:
      "For Glass Works, please share:\n\n📏 Area (Length × Width, in feet)\n🏙️ City\n🔩 Glass Type (Tempered, Frosted, Tinted, Clear)\n🔩 Thickness (6mm, 8mm, 10mm, 12mm)\n📋 Design reference or drawing\n\nShare these details with our Support Team — they will provide your confirmed quotation.",
    material:
      "Materials available at Get Estimates:\n\n🔩 MS Steel (Mild Steel) — most common, strong, ideal with powder coat\n🔩 GI Steel (Galvanized) — rust-resistant, better for outdoor use\n🔩 Stainless Steel 304 — semi-corrosion resistant, indoor/outdoor\n🔩 Stainless Steel 316 — marine grade, ideal near water\n🔩 Aluminum — lightweight, rust-free, ideal for windows/doors\n🔩 Tempered Glass — strong and safe\n🔩 WPC (Wood Plastic Composite) — wood appearance, weatherproof\n🔩 ACP Panel — lightweight exterior cladding\n\nAsk me about any specific material for more details!",
    process:
      "Here is how a project works at Get Estimates:\n\n1️⃣ Place Order — share project details on WhatsApp or the website\n2️⃣ Drawings — upload house elevation, AutoCAD, sketch, or photo\n3️⃣ Site Measurement — our team visits for accurate dimensions\n4️⃣ Design Approval — manufacturing begins after your approval\n5️⃣ Manufacturing — 7–21 working days depending on project size\n6️⃣ Installation — our team handles professional installation\n7️⃣ Payment — advance on confirmation, remaining on completion\n8️⃣ Warranty — provided on every project\n\nFor a detailed timeline and payment schedule, please talk to our Support Team.",
    design:
      "Design styles available at Get Estimates:\n\n🏛️ Modern — clean lines, minimalist look, dark or matte finishes\n🌿 Minimalist — simple, functional, less ornamentation\n🏰 Spanish — curved elements, wrought iron feel, classic details\n👑 Victorian — ornate, decorative, intricate patterns\n💎 Luxury Villa — premium materials, custom design, high-end finish\n\nYou can also send a reference image — it helps our Support Team understand your taste and create an accurate quotation.",
  };
}

// ---------------------------------------------------------------------------
// Utility helpers
// ---------------------------------------------------------------------------

function jsonResponse(body: unknown, init: ResponseInit = {}) {
  const headers = new Headers(init.headers);
  for (const [key, value] of Object.entries(JSON_HEADERS)) {
    headers.set(key, value);
  }
  return new Response(JSON.stringify(body), { ...init, headers });
}

function normalizeText(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function applyAssistantIdentity(value: string): string {
  return value
    .replace(/\b(?:the\s+)?Get Estimates AI Assistant\b/gi, "Esti, the Get Estimates Design Concierge")
    .replace(/\b(?:the\s+)?AI Assistant\b/gi, "Esti");
}

function stableIdentifier(value: string): string {
  let hash = 2166136261;
  for (let index = 0; index < value.length; index += 1) {
    hash ^= value.charCodeAt(index);
    hash = Math.imul(hash, 16777619);
  }
  return (hash >>> 0).toString(36).toUpperCase().padStart(7, "0").slice(0, 7);
}

function buildChatId(rawSessionId: string): string {
  const normalized = rawSessionId.trim();
  if (/^GE-CHAT-[A-Z0-9-]+$/i.test(normalized)) return normalized.toUpperCase();
  return `GE-CHAT-${stableIdentifier(normalized || "anonymous-chat")}`;
}

function buildTicketId(chatId: string): string {
  return `GE-TKT-${stableIdentifier(chatId)}`;
}

function buildChatUiCard(decision: ChatDecision): ChatUiCard {
  if (decision.reason === "support_resolved") {
    return {
      kind: "support_feedback",
      title: "How was your support experience?",
      subtitle: "Your feedback is linked to the same support ticket.",
      items: ["Was your issue solved by our team?", "Choose a rating from 1 to 5."],
      actions: [1, 2, 3, 4, 5].map((rating) => ({
        id: `rating_${rating}`,
        label: `${rating} star${rating === 1 ? "" : "s"}`,
        type: "rating" as const,
        value: `Rate support ${rating}`,
      })),
    };
  }

  if (decision.reason === "support_rating_received") {
    return {
      kind: "support_feedback",
      title: "Feedback received",
      items: ["Thank you. Your rating has been linked to this chat."],
      actions: [],
    };
  }

  if (decision.handoff) {
    return {
      kind: "support_connection",
      title: "Connect with Support Team",
      subtitle: "The support agent will ask for any remaining information.",
      items: ["Chat and customer context shared", "Support ticket created from this chat ID"],
      actions: [
        {id: "connect_support", label: "Continue on WhatsApp", type: "connect_support", value: "connect_support"},
        {id: "resolved", label: "My issue was solved", type: "feedback", value: "My support issue is resolved"},
      ],
    };
  }

  if (decision.reason.includes("material")) {
    return {
      kind: "material_suggestions",
      title: "Recommended material options",
      subtitle: "The AI can compare these before a confirmed quotation.",
      items: [
        "MS Steel - strong and economical for most gates and fabrication",
        "GI Steel - better outdoor rust resistance",
        "Aluminum - lightweight, rust-free and low-maintenance",
        "SS 304 / SS 316 - premium corrosion resistance",
      ],
      actions: [
        {id: "compare_ms_gi", label: "Compare MS vs GI", type: "quick_reply", value: "Compare MS Steel and GI Steel for my project"},
        {id: "best_material", label: "Choose for my project", type: "quick_reply", value: "Help me choose the best material for my project"},
      ],
    };
  }

  return {
    kind: "guidance",
    title: decision.mode,
    items: [],
    actions: [
      {id: "materials", label: "Material suggestions", type: "quick_reply", value: "Suggest suitable materials for my project"},
      {id: "estimate_factors", label: "Estimate factors", type: "quick_reply", value: "What affects the estimate for my project?"},
      {id: "support", label: "Talk to Support", type: "quick_reply", value: "Talk to Support Team"},
    ],
  };
}

function allowedOrigin(origin: string, env: Env): boolean {
  if (!origin) return true;
  const configured = (env.ALLOWED_ORIGINS ?? "")
    .split(",")
    .map((value) => value.trim())
    .filter(Boolean);
  const defaults = [
    "https://get-estimates-website.web.app",
    "https://getestimates.pk",
    "https://www.getestimates.pk",
    "http://localhost:5173",
    "http://localhost:3000",
  ];
  return [...new Set([...configured, ...defaults])].includes(origin);
}

function clientAddress(request: Request): string {
  return request.headers.get("cf-connecting-ip") || "anonymous";
}

function withCors(response: Response, request: Request, env: Env): Response {
  const origin = request.headers.get("origin") ?? "";
  const headers = new Headers(response.headers);
  if (origin && allowedOrigin(origin, env)) {
    headers.set("access-control-allow-origin", origin);
    headers.set("vary", "Origin");
  }
  return new Response(response.body, {
    status: response.status,
    statusText: response.statusText,
    headers,
  });
}

async function enforceWorkerRateLimit(
  request: Request,
  env: Env,
  bucket: string,
  limit: number,
): Promise<Response | null> {
  const minute = Math.floor(Date.now() / 60_000);
  const address = clientAddress(request);
  if (env.RATE_LIMITER) {
    const result = await env.RATE_LIMITER.limit({
      key: `${bucket}:${address}`,
    });
    return result.success
      ? null
      : jsonResponse({ok: false, error: "rate_limited"}, {status: 429});
  }
  if (requiresDurableRateLimiter(env)) {
    return jsonResponse(
      {ok: false, error: "rate_limiter_not_configured"},
      {status: 503},
    );
  }
  const key = new Request(
    `https://get-estimates-whatchimp-bot.local/ratelimit/${bucket}/${address}/${minute}`,
  );
  const cache = caches.default;
  const existing = await cache.match(key);
  const count = existing ? Number(await existing.text()) || 0 : 0;
  if (count >= limit) {
    return jsonResponse({ ok: false, error: "rate_limited" }, { status: 429 });
  }
  await cache.put(
    key,
    new Response(String(count + 1), {
      headers: { "cache-control": "public, max-age=60" },
    }),
  );
  return null;
}

function parsePositiveInt(value: unknown, fallback: number): number {
  const parsed = Number.parseInt(String(value ?? ""), 10);
  return Number.isFinite(parsed) && parsed > 0 ? parsed : fallback;
}

function constantTimeEqual(left: string, right: string): boolean {
  if (left.length !== right.length) return false;
  let result = 0;
  for (let index = 0; index < left.length; index += 1) {
    result |= left.charCodeAt(index) ^ right.charCodeAt(index);
  }
  return result === 0;
}

function bytesToHex(bytes: ArrayBuffer): string {
  return [...new Uint8Array(bytes)]
    .map((value) => value.toString(16).padStart(2, "0"))
    .join("");
}

async function sha256Hex(value: string): Promise<string> {
  return bytesToHex(
    await crypto.subtle.digest("SHA-256", new TextEncoder().encode(value)),
  );
}

async function hmacSha256Hex(secret: string, value: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  return bytesToHex(
    await crypto.subtle.sign(
      "HMAC",
      key,
      new TextEncoder().encode(value),
    ),
  );
}

async function verifyWhatChimpWebhook(
  request: Request,
  rawBody: string,
  env: Env,
): Promise<boolean> {
  const secret = normalizeText(env.WHATCHIMP_WEBHOOK_SECRET);
  const timestamp = normalizeText(request.headers.get("x-whatchimp-timestamp"));
  const supplied = normalizeText(
    request.headers.get("x-whatchimp-signature") ||
      request.headers.get("x-webhook-signature"),
  ).replace(/^sha256=/i, "");
  if (!secret || !timestamp || !supplied) return false;
  const timestampMs = Number(timestamp) * 1000;
  if (!Number.isFinite(timestampMs) || Math.abs(Date.now() - timestampMs) > 5 * 60_000) {
    return false;
  }
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(`${timestamp}.${rawBody}`),
  );
  return constantTimeEqual(bytesToHex(signature), supplied.toLowerCase());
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

function isFabricationTopic(message: string): boolean {
  const text = message.toLowerCase();
  return FABRICATION_KEYWORDS.some((kw) => text.includes(kw));
}

function isMaterialTopic(message: string): boolean {
  const text = message.toLowerCase();
  // Avoid matching "material" alone when it's part of a price/quote query
  if (includesPattern(text, PRICE_PATTERNS)) return false;
  return (
    MATERIAL_KEYWORDS.some((kw) => text.includes(kw)) ||
    /\b(which|what|best)\s+(material|metal)\b|\b(material|metal)\s+(is\s+)?(best|better|recommended)\b/i.test(
      text,
    )
  );
}

function isMainGateMaterialQuestion(message: string): boolean {
  const text = message.toLowerCase();
  return (
    (text.includes("gate") || text.includes("darwaza")) &&
    (text.includes("material") || text.includes("steel") || text.includes("aluminum"))
  );
}

function isProcessTopic(message: string): boolean {
  const text = message.toLowerCase();
  return PROCESS_KEYWORDS.some((kw) => text.includes(kw));
}

function isDesignStyleTopic(message: string): boolean {
  const text = message.toLowerCase();
  return DESIGN_STYLE_KEYWORDS.some((kw) => text.includes(kw));
}

function hasKeyword(message: string, keywords: string[]): boolean {
  const text = message.toLowerCase();
  return keywords.some((keyword) => text.includes(keyword));
}

function isCategoryQuestion(message: string): boolean {
  const text = message.toLowerCase();
  return /\b(?:which|what)\s+(?:project\s+|fabrication\s+|product\s+)?categories\b/
    .test(text) ||
    text.includes("what categories") ||
    text.includes("categories do you support") ||
    text.includes("what services do you offer") ||
    text.includes("what fabrication services") ||
    text.includes("what products do you offer");
}

function isRoomDoorQuestion(message: string): boolean {
  const text = message.toLowerCase();
  return text.includes("room door") || text.includes("bedroom door") ||
    text.includes("internal door") || text.includes("interior door");
}

function isEntranceDoorQuestion(message: string): boolean {
  const text = message.toLowerCase();
  return text.includes("entrance door") || text.includes("front door") ||
    text.includes("main door") || text.includes("exterior door");
}

function isWindowQuestion(message: string): boolean {
  return message.toLowerCase().includes("window");
}

function isWardrobeQuestion(message: string): boolean {
  return message.toLowerCase().includes("wardrobe") ||
    message.toLowerCase().includes("closet");
}

function isKitchenQuestion(message: string): boolean {
  const text = message.toLowerCase();
  return text.includes("kitchen") || text.includes("cabinet");
}

function isCeilingQuestion(message: string): boolean {
  return message.toLowerCase().includes("ceiling") ||
    message.toLowerCase().includes("false ceiling");
}

function specificMaterialGuidance(message: string): string | null {
  if (isRoomDoorQuestion(message)) {
    return "For room or bedroom doors, common choices are MDF/HDF with laminate or paint, solid wood or veneer for a premium look, WPC for moisture resistance, and glass accents for a modern design. MDF with a quality laminate is a practical indoor option; WPC is better for humid areas. Final selection depends on room use, budget, design, and hardware.";
  }
  if (isEntranceDoorQuestion(message)) {
    return "For an entrance door, MS steel is strong and customizable, stainless steel gives a premium corrosion-resistant finish, aluminum is lightweight and rust-free, and solid wood gives a traditional look. For most exposed residential entrances, a properly primed and powder-coated steel door is a practical choice. The final choice depends on security, weather exposure, size, and design.";
  }
  if (isWindowQuestion(message)) {
    return "Common window materials are aluminum, uPVC, steel, and glass. Aluminum is lightweight and durable, uPVC provides good insulation and low maintenance, steel is strong for grills or heavy frames, and glass can be clear, tinted, frosted, or tempered. The best choice depends on ventilation, weather, security, and the opening size.";
  }
  if (isWardrobeQuestion(message)) {
    return "Wardrobes commonly use laminated MDF/HDF, plywood, solid wood or veneer, WPC for moisture-prone areas, and glass or mirror panels for shutters. Laminated board is a practical low-maintenance choice; plywood or veneer gives a stronger premium finish. Hardware quality and internal layout are also important.";
  }
  if (isKitchenQuestion(message)) {
    return "Kitchen cabinets commonly use laminated MDF/HDF, plywood, acrylic, membrane finish, aluminum, or WPC. Plywood and aluminum are useful for moisture-prone kitchens, while laminated MDF/HDF offers many colors at a practical cost. The final choice depends on moisture, hardware, layout, and maintenance preference.";
  }
  return null;
}

function hasPaintQuestion(message: string): boolean {
  return hasKeyword(message, PAINT_KEYWORDS);
}

function hasConstructionQuestion(message: string): boolean {
  return hasKeyword(message, CONSTRUCTION_KEYWORDS);
}

function isGeneralHelpQuestion(message: string): boolean {
  const text = message.toLowerCase();
  return text.includes("what can you help") ||
    text.includes("what do you help") ||
    text.includes("general guidance") ||
    text.includes("need guidance") ||
    text.includes("need advice") ||
    text.includes("can you guide me") ||
    text.includes("what support do you provide");
}

/**
 * Returns the most appropriate fabrication category reply based on what the
 * customer mentioned, falling back to the generic fabrication reply.
 */
function getSpecificFabricationReply(
  message: string,
  replies: ReturnType<typeof localizedReplies>,
): string {
  const text = message.toLowerCase();

  if (
    text.includes("main gate") ||
    text.includes("main darwaza") ||
    /مین گیٹ|مین دروازہ/.test(message)
  ) {
    return replies.mainGate;
  }
  if (
    text.includes("railing") ||
    text.includes("handrail") ||
    /ریلنگ/.test(message)
  ) {
    return replies.railing;
  }
  if (
    text.includes("staircase") ||
    text.includes("stairs") ||
    text.includes("seerhian") ||
    text.includes("seerhi") ||
    /سیڑھی|زینہ/.test(message)
  ) {
    return replies.staircase;
  }
  if (text.includes("pergola") || /پرگولا/.test(message)) {
    return replies.pergola;
  }
  if (
    (text.includes("aluminum") || text.includes("aluminium")) &&
    !text.includes("glass")
  ) {
    return replies.aluminumWorks;
  }
  if (text.includes("glass") || /شیشہ/.test(message)) {
    return replies.glassWorks;
  }
  if (
    text.includes("gate") ||
    text.includes("darwaza") ||
    /گیٹ|دروازہ/.test(message)
  ) {
    return replies.mainGate;
  }
  if (
    text.includes("grill") ||
    text.includes("safety grill") ||
    /گرل|جالی/.test(message)
  ) {
    return replies.fabrication;
  }

  return replies.fabrication;
}

// ---------------------------------------------------------------------------
// Fallback deterministic guidance
// ---------------------------------------------------------------------------

function getFallbackGuidance(message: string): string {
  const text = message.toLowerCase();
  const replies = localizedReplies(detectLanguage(message));

  if (isGreeting(text)) return replies.welcome;

  // Fabrication categories (most specific first)
  if (
    text.includes("main gate") ||
    text.includes("main darwaza") ||
    /مین گیٹ|مین دروازہ/.test(message)
  ) {
    return replies.mainGate;
  }
  if (text.includes("railing") || text.includes("handrail") || /ریلنگ/.test(message)) {
    return replies.railing;
  }
  if (
    text.includes("staircase") ||
    text.includes("stairs") ||
    text.includes("seerhian") ||
    text.includes("seerhi") ||
    /سیڑھی|زینہ/.test(message)
  ) {
    return replies.staircase;
  }
  if (text.includes("pergola") || /پرگولا/.test(message)) {
    return replies.pergola;
  }
  if (
    (text.includes("aluminum") || text.includes("aluminium")) &&
    text.includes("work")
  ) {
    return replies.aluminumWorks;
  }
  if (text.includes("glass") || text.includes("tempered") || /شیشہ/.test(message)) {
    return replies.glassWorks;
  }

  // Material guidance
  if (isMaterialTopic(text)) {
    return replies.material;
  }

  // Process guidance
  if (isProcessTopic(text)) {
    return replies.process;
  }

  // Design style guidance
  if (isDesignStyleTopic(text)) {
    return replies.design;
  }

  // Kitchen
  if (
    text.includes("kitchen") ||
    text.includes("cabinet") ||
    /کچن|کیبنٹ/.test(message)
  ) {
    return replies.kitchen;
  }

  // Ceiling
  if (text.includes("ceiling") || text.includes("chhat") || /چھت|سیلنگ/.test(message)) {
    return replies.ceiling;
  }

  // Room / space
  if (
    text.includes("living room") ||
    text.includes("bedroom") ||
    text.includes("bathroom") ||
    text.includes("dining") ||
    text.includes("office") ||
    text.includes("room design") ||
    text.includes("kamra") ||
    /کمرہ|روم|بیڈروم|لیونگ روم/.test(message)
  ) {
    return replies.room;
  }

  // Measurements / size
  if (
    text.includes("measurement") ||
    text.includes("size") ||
    text.includes("sqft") ||
    text.includes("nap") ||
    /ناپ|سائز|فٹ|پیمائش/.test(message)
  ) {
    return replies.measurement;
  }

  // Style (design style)
  if (
    text.includes("modern") ||
    text.includes("luxury") ||
    text.includes("minimal") ||
    text.includes("classic") ||
    text.includes("style") ||
    text.includes("design") ||
    /انداز|اسٹائل|ڈیزائن/.test(message)
  ) {
    return replies.style;
  }

  // Generic gate/door/grill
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

// ---------------------------------------------------------------------------
// Workers AI guidance
// ---------------------------------------------------------------------------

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
    "You are Esti, the Get Estimates Design Concierge for a fabrication marketplace in Pakistan.",
    "Your name is Esti. If you introduce yourself, say: I’m Esti, your Get Estimates Design Concierge. Never call yourself AI Assistant in customer-facing text.",
    "You help customers with fabrication, architecture preparation, interior design concepts, commercial project planning, materials, measurements, drawings, installation, maintenance, and the Get Estimates process in Pakistan.",
    "You also guide customers on design styles (Modern, Minimalist, Spanish, Victorian, Luxury Villa), materials (MS Steel, GI Steel, SS 304, SS 316, Aluminum, Tempered Glass, WPC, ACP), and practical tradeoffs.",
    "STRICT RULE: Never give any price, price range, cost estimate, rate, or budget figure. All pricing is handled by the Support Team only via our official App & Portal flow.",
    "You may explain which project details affect pricing and compare economical versus premium options without inventing figures.",
    "Only direct the customer to Support when they request an exact/final price, quotation, negotiation, or a human agent. Otherwise answer the question fully.",
    "When a customer mentions a fabrication category, ask for: city, dimensions (width × height or area or RFT), material preference, finish preference, and design reference or drawing.",
    "Answer directly first, then give concise practical guidance and ask at most one useful follow-up question.",
    "Do not claim that a file, image, measurement, site condition, structural detail, availability, or policy was verified when it was not.",
    "If a customer asks about materials, explain the options available (MS Steel, GI Steel, SS 304, SS 316, Aluminum, Tempered Glass, WPC, ACP) and their use cases.",
    "If a customer asks about the process, explain the 8 steps: order → drawings → site measurement → design approval → manufacturing → installation → payment → warranty.",
    "If a customer asks about design styles, explain Modern, Minimalist, Spanish, Victorian, Luxury Villa and suggest they send a reference image.",
    languageInstruction,
    extraContext ? `Website context:\n${extraContext}` : "",
    `Customer message: ${message}`,
  ]
    .filter(Boolean)
    .join("\n");

  try {
    const result = await env.AI.run("@cf/meta/llama-3.3-70b-instruct-fp8-fast", {
      messages: [
        {
          role: "system",
          content:
            "You are Esti, the Get Estimates Design Concierge. Answer relevant fabrication, architecture, interior, material, process, and commercial planning questions directly. Never call yourself AI Assistant in customer-facing text. Never invent price figures or confirmed project facts. Escalate only confirmed quotation requests or explicit human requests. Always use the customer's language/script.",
        },
        { role: "user", content: prompt },
      ],
      max_tokens: 450,
    });

    const response = result as { response?: string };
    const generated = normalizeText(response.response);
    if (!generated) return null;

    // Treat the model as advisory: discard any answer that breaks the product
    // policy so the deterministic Support Team fallback can take over.
    if (
      includesPattern(generated, PRICE_FIGURE_PATTERNS)
    ) {
      return null;
    }
    return applyAssistantIdentity(generated);
  } catch {
    return null;
  }
}

// ---------------------------------------------------------------------------
// Core decision engine
// ---------------------------------------------------------------------------

async function decideReply(
  message: string,
  env: Env,
  extraContext = "",
): Promise<ChatDecision> {
  const trimmed = message.trim();
  const replies = localizedReplies(detectLanguage(trimmed));

  // ── Empty message ──────────────────────────────────────────────────────────
  if (!trimmed) {
    return {
      mode: "AI Assistant",
      reply: "Please send your project question or tell me whether you need help with a design, material, measurement, process, or confirmed quotation.",
      handoff: false,
      reason: "empty_message",
    };
  }

  if (includesPattern(trimmed, SUPPORT_NOT_RESOLVED_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: "I’m sorry the issue is still open. I’m reconnecting you with the Support Team on the same ticket so an agent can review what remains and continue from the existing conversation.",
      handoff: true,
      reason: "support_not_resolved",
    };
  }

  const supportRating = trimmed.match(SUPPORT_RATING_PATTERN)?.[1];
  if (supportRating) {
    return {
      mode: "AI Assistant",
      reply: `Thank you for rating the Get Estimates Support Team ${supportRating} out of 5. Your feedback has been recorded against this chat.`,
      handoff: false,
      reason: "support_rating_received",
    };
  }

  if (includesPattern(trimmed, SUPPORT_RESOLVED_PATTERNS)) {
    return {
      mode: "AI Assistant",
      reply: "I’m glad the Support Team helped. Was your issue fully solved, and how would you rate the support from 1 to 5?",
      handoff: false,
      reason: "support_resolved",
    };
  }

  if (includesPattern(trimmed, PRICE_EDUCATION_PATTERNS)) {
    return {
      mode: "AI Assistant",
      reply: await getAiGuidance(trimmed, env, extraContext) ??
        "Project pricing is mainly affected by verified dimensions, material grade and thickness, design complexity, finish, hardware, site access, transport, and installation requirements. Simpler designs and standard materials are usually more economical, while premium grades, detailed patterns, automation, special finishes, and difficult installation increase the cost. Share the project category and intended use, and I can help you compare the practical options without inventing a price.",
      handoff: false,
      reason: "pricing_education",
    };
  }

  // ── Confirmed price / quote / negotiation → Support Team ──────────────────
  if (includesPattern(trimmed, PRICE_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.priceHandoff,
      handoff: true,
      reason: "real_price_requested",
    };
  }

  // ── Interior designing → always Support Team ───────────────────────────────
  if (hasKeyword(trimmed, DOCUMENT_KEYWORDS) &&
      (trimmed.toLowerCase().includes("upload") ||
       trimmed.toLowerCase().includes("pdf") ||
       trimmed.toLowerCase().includes("autocad") ||
       trimmed.toLowerCase().includes("cad"))) {
    return {
      mode: "AI Assistant",
      reply: "You can prepare a house elevation, AutoCAD/CAD drawing, PDF, sketch, or reference image. Include the project category, dimensions, city, preferred material, finish, and any design notes. These details help the Support Team and verified fabricators prepare an accurate quotation.",
      handoff: false,
      reason: "document_guidance",
    };
  }

  if (isCategoryQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "Get Estimates supports Main Gates, Railings and Grills, Staircases, Steel Pergolas, Aluminum Works, Glass Works, Ceilings, Doors, Windows, Kitchens, Wardrobes, and other fabrication projects. Tell me the category you are interested in and I can guide you on designs, materials, measurements, and the project process.",
      handoff: false,
      reason: "category_guidance",
    };
  }

  // Category-specific material questions must be answered directly before any
  // broad fabrication/category fallback can attach a quotation checklist or
  // inspiration gallery. This keeps questions such as "which materials are
  // used in a room door?" focused and useful.
  if (isRoomDoorQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: specificMaterialGuidance(trimmed) ?? replies.material,
      handoff: false,
      reason: "room_door_material_guidance",
    };
  }

  if (isEntranceDoorQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: specificMaterialGuidance(trimmed) ?? replies.material,
      handoff: false,
      reason: "entrance_door_material_guidance",
    };
  }

  if (isCeilingQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "Ceiling options include gypsum board, PVC, wooden or WPC panels, metal ceilings, and simple paint or molding designs. Common styles are modern layered, tray, cove-lighting, minimalist, and decorative designs. Share the room type, length, width, lighting needs, city, and a reference image for more specific guidance.",
      handoff: false,
      reason: "ceiling_guidance",
    };
  }

  if (hasPaintQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "For steel fabrication, the usual paint system is surface cleaning and rust removal, an anti-rust or epoxy primer, and a compatible exterior topcoat such as enamel or polyurethane. Powder coating is another durable option when the item can be taken to a coating facility. For aluminum, use a compatible pretreatment and aluminum-rated coating; for wood, use a wood primer, sealer, and exterior topcoat. The correct system depends on the material, indoor/outdoor exposure, and desired finish.",
      handoff: false,
      reason: "paint_guidance",
    };
  }

  if (hasConstructionQuestion(trimmed)) {
    const glassSealant = trimmed.toLowerCase().includes("sealant") &&
      trimmed.toLowerCase().includes("glass");
    return {
      mode: "AI Assistant",
      reply: glassSealant
        ? "For glass work, use a compatible neutral-cure or structural silicone specified for the glass, frame, and outdoor exposure. The surface should be clean and dry, and the sealant must be compatible with aluminum, uPVC, or the selected frame. The Support Team or installer should confirm the exact product for the glass thickness and fixing system."
        : "A typical fabrication project may require: verified measurements, the main frame or panels, hinges and locks for doors/gates, handles, anchors or brackets, fasteners, sealant, primer and finish, glass or infill panels where applicable, and site preparation for installation. Ceilings may also need a framing grid, boards or panels, joint treatment, lighting points, and electrical coordination. The exact list depends on the category, dimensions, wall or floor condition, and design.",
      handoff: false,
      reason: "construction_requirements_guidance",
    };
  }

  if (hasKeyword(trimmed, SAFETY_KEYWORDS)) {
    return {
      mode: "AI Assistant",
      reply: "Safety depends on the project and site. Use tempered or laminated safety glass where required, secure gates and railings to a sound structure, verify anchors and load capacity, avoid sharp exposed edges, and keep stairs and floors slip-resistant. A qualified fabricator or site professional should confirm structural, fire, electrical, and child-safety requirements for the actual site.",
      handoff: false,
      reason: "safety_guidance",
    };
  }

  if (isMaterialTopic(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: hasKeyword(trimmed, SAFETY_KEYWORDS)
        ? "Safety depends on the project and site. Tempered glass is stronger and safer than ordinary glass, but a railing still needs the correct glass thickness, edge protection, approved clamps or channels, secure anchors, and professional installation. Laminated safety glass may be preferred where impact or fall protection is a concern. The installer should confirm the fixing system for the actual span and load."
        : isMainGateMaterialQuestion(trimmed)
        ? "For a Main Gate, the most commonly used materials are:\n\n🔩 MS Steel (Mild Steel) — strong, cost-effective, and suitable for custom designs and powder coating.\n🛡️ GI Steel — better rust resistance for outdoor gates.\n✨ Stainless Steel 304 — a premium, corrosion-resistant option for a modern finish.\n🪶 Aluminum — lightweight and rust-free, but usually less heavy-duty than steel.\n\nFor most residential main gates, MS Steel with a good anti-rust primer and powder-coated finish is the practical choice. The best option depends on your city, exposure to weather, gate size, and design."
        : specificMaterialGuidance(trimmed) ?? replies.material,
      handoff: false,
      reason: "material_guidance",
    };
  }

  if (hasPaintQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "For steel fabrication, the usual paint system is surface cleaning and rust removal, an anti-rust or epoxy primer, and a compatible exterior topcoat such as enamel or polyurethane. Powder coating is another durable option when the item can be taken to a coating facility. For aluminum, use a compatible pretreatment and aluminum-rated coating; for wood, use a wood primer, sealer, and exterior topcoat. The correct system depends on the material, indoor/outdoor exposure, and desired finish.",
      handoff: false,
      reason: "paint_guidance",
    };
  }

  if (hasConstructionQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "A typical fabrication project may require: verified measurements, the main frame or panels, hinges and locks for doors/gates, handles, anchors or brackets, fasteners, sealant, primer and finish, glass or infill panels where applicable, and site preparation for installation. Ceilings may also need a framing grid, boards or panels, joint treatment, lighting points, and electrical coordination. The exact list depends on the category, dimensions, wall or floor condition, and design.",
      handoff: false,
      reason: "construction_requirements_guidance",
    };
  }

  const earlyLower = trimmed.toLowerCase();
  if (earlyLower.includes("what information") ||
      earlyLower.includes("what details") ||
      earlyLower.includes("what do you need") ||
      earlyLower.includes("project requirements")) {
    return {
      mode: "AI Assistant",
      reply: "For a useful project request, share the category, city, dimensions or area, preferred material, finish or color, design style, reference image or drawing, installation requirement, and target timeline. The Support Team uses these details for the confirmed quotation.",
      handoff: false,
      reason: "project_requirements_guidance",
    };
  }

  if (earlyLower.includes("installation") || earlyLower.includes("install")) {
    return {
      mode: "AI Assistant",
      reply: "Installation is arranged after design approval and site measurements. Please share the project category, city, site location, dimensions, access details, and preferred timeline. The Support Team will confirm installation availability and scheduling.",
      handoff: false,
      reason: "installation_guidance",
    };
  }

  if (isGeneralHelpQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "I can help with fabrication categories, material selection, designs, colors and finishes, measurements, drawings and reference images, construction requirements, site preparation, installation, maintenance, timelines, warranty guidance, and preparing your details for a confirmed Support Team quotation.",
      handoff: false,
      reason: "general_help_guidance",
    };
  }

  if (hasKeyword(trimmed, SAFETY_KEYWORDS)) {
    return {
      mode: "AI Assistant",
      reply: "Safety depends on the project and site. Use tempered or laminated safety glass where required, secure gates and railings to a sound structure, verify anchors and load capacity, avoid sharp exposed edges, and keep stairs and floors slip-resistant. A qualified fabricator or site professional should confirm structural, fire, electrical, and child-safety requirements for the actual site.",
      handoff: false,
      reason: "safety_guidance",
    };
  }

  if (includesPattern(trimmed, ARCHITECTURE_PATTERNS)) {
    return {
      mode: "AI Assistant",
      reply: await getAiGuidance(trimmed, env, extraContext) ?? "I can help you prepare an architecture brief, review the information needed for a floor plan or elevation, and explain how to organize room sizes, circulation, light, ventilation, and reference drawings. Share the plot size, floors, rooms, city, and whether you need a floor plan, elevation, or drawing checklist.",
      handoff: false,
      reason: "architecture_guidance",
    };
  }

  if (includesPattern(trimmed, INTERIOR_PATTERNS)) {
    return {
      mode: "AI Assistant",
      reply: await getAiGuidance(trimmed, env, extraContext) ?? "I can guide you on interior style, layout, color palette, materials, lighting, storage, ceiling, furniture coordination, and the information needed for a design brief. Tell me the room type, approximate size, preferred style, colors, and any reference image you like.",
      handoff: false,
      reason: "interior_guidance",
    };
  }

  // ── Commercial / complex project planning ─────────────────────────────────
  if (includesPattern(trimmed, COMMERCIAL_PATTERNS)) {
    return {
      mode: "AI Assistant",
      reply: await getAiGuidance(trimmed, env, extraContext) ?? "For a commercial project, start with the site, scope, quantities, drawings, material specifications, finish schedule, access restrictions, safety requirements, target timeline, and approval process. I can help you prepare this brief and identify missing details before the Support Team produces a confirmed quotation.",
      handoff: false,
      reason: "commercial_planning_guidance",
    };
  }

  // ── Human / support agent requested ───────────────────────────────────────
  if (isCategoryQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "Get Estimates supports Main Gates, Railings and Grills, Staircases, Steel Pergolas, Aluminum Works, Glass Works, Ceilings, Doors, Windows, Kitchens, Wardrobes, and other fabrication projects. Tell me the category you are interested in and I can guide you on designs, materials, measurements, and the project process.",
      handoff: false,
      reason: "category_guidance",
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

  // ── Confusion / unclear ────────────────────────────────────────────────────
  if (includesPattern(trimmed, UNCLEAR_PATTERNS)) {
    return {
      mode: "AI Assistant",
      reply: "I may have misunderstood you. Please tell me the project category and the exact point you want help with—for example material selection, design, measurements, installation, process, or a confirmed quotation—and I’ll answer that directly.",
      handoff: false,
      reason: "understanding_failed",
    };
  }

  // ── Greeting ───────────────────────────────────────────────────────────────
  if (isGeneralHelpQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "I can help with fabrication categories, material selection, designs, colors and finishes, measurements, drawings and reference images, construction requirements, site preparation, installation, maintenance, timelines, warranty guidance, and preparing your details for a confirmed Support Team quotation.",
      handoff: false,
      reason: "general_help_guidance",
    };
  }

  if (hasKeyword(trimmed, SAFETY_KEYWORDS)) {
    return {
      mode: "AI Assistant",
      reply: "Safety depends on the project and site. Use tempered or laminated safety glass where required, secure gates and railings to a sound structure, verify anchors and load capacity, avoid sharp exposed edges, and keep stairs and floors slip-resistant. A qualified fabricator or site professional should confirm structural, fire, electrical, and child-safety requirements for the actual site.",
      handoff: false,
      reason: "safety_guidance",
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

  // ── Fabrication category topic (Main Gate, Railing, Staircase, etc.) ──────
  // Material questions must win over the category keyword. For example,
  // "best material for railing" is guidance, not a quotation checklist.
  if (isCategoryQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "Get Estimates supports Main Gates, Railings and Grills, Staircases, Steel Pergolas, Aluminum Works, Glass Works, Ceilings, Doors, Windows, Kitchens, Wardrobes, and other fabrication projects. Tell me the category you are interested in and I can guide you on designs, materials, measurements, and the project process.",
      handoff: false,
      reason: "category_guidance",
    };
  }

  if (isCeilingQuestion(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: "Ceiling options include gypsum board, PVC, wooden or WPC panels, metal ceilings, and simple paint or molding designs. Common styles are modern layered, tray, cove-lighting, minimalist, and decorative designs. Share the room type, length, width, lighting needs, city, and a reference image for more specific guidance.",
      handoff: false,
      reason: "ceiling_guidance",
    };
  }

  const lowerTrimmed = trimmed.toLowerCase();
  if (lowerTrimmed.includes("what information") ||
      lowerTrimmed.includes("what details") ||
      lowerTrimmed.includes("what do you need") ||
      lowerTrimmed.includes("project requirements")) {
    return {
      mode: "AI Assistant",
      reply: "For a useful project request, share the category, city, dimensions or area, preferred material, finish or color, design style, reference image or drawing, installation requirement, and target timeline. The Support Team uses these details for the confirmed quotation.",
      handoff: false,
      reason: "project_requirements_guidance",
    };
  }

  if (lowerTrimmed.includes("installation") || lowerTrimmed.includes("install")) {
    return {
      mode: "AI Assistant",
      reply: "Installation is arranged after design approval and site measurements. Please share the project category, city, site location, dimensions, access details, and preferred timeline. The Support Team will confirm installation availability and scheduling.",
      handoff: false,
      reason: "installation_guidance",
    };
  }

  if (hasKeyword(trimmed, MAINTENANCE_KEYWORDS)) {
    return {
      mode: "AI Assistant",
      reply: "For routine maintenance, clean the surface with mild soap and water, avoid abrasive chemicals, dry it after washing, and touch up scratches or exposed steel quickly with a compatible primer and finish. For outdoor steel, check joints and edges regularly for early rust. The exact maintenance depends on the material and finish.",
      handoff: false,
      reason: "maintenance_guidance",
    };
  }

  if (hasKeyword(trimmed, FINISH_KEYWORDS)) {
    return {
      mode: "AI Assistant",
      reply: "Finish guidance: powder coating is durable and suitable for outdoor MS or GI steel; paint is easier to repair but needs more upkeep; polish suits stainless steel; anodized or powder-coated finishes suit aluminum; and wood finish creates a warmer decorative look. Share the category and whether it is indoors or outdoors for a more specific recommendation.",
      handoff: false,
      reason: "finish_guidance",
    };
  }

  if (hasKeyword(trimmed, DOCUMENT_KEYWORDS) &&
      (trimmed.toLowerCase().includes("upload") ||
       trimmed.toLowerCase().includes("pdf") ||
       trimmed.toLowerCase().includes("autocad") ||
       trimmed.toLowerCase().includes("cad"))) {
    return {
      mode: "AI Assistant",
      reply: "You can prepare a house elevation, AutoCAD/CAD drawing, PDF, sketch, or reference image. Include the project category, dimensions, city, preferred material, finish, and any design notes. These details help the Support Team and verified fabricators prepare an accurate quotation.",
      handoff: false,
      reason: "document_guidance",
    };
  }

  if (isMaterialTopic(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: isMainGateMaterialQuestion(trimmed)
        ? "For a Main Gate, the most commonly used materials are:\n\n🔩 MS Steel (Mild Steel) — strong, cost-effective, and suitable for custom designs and powder coating.\n🛡️ GI Steel — better rust resistance for outdoor gates.\n✨ Stainless Steel 304 — a premium, corrosion-resistant option for a modern finish.\n🪶 Aluminum — lightweight and rust-free, but usually less heavy-duty than steel.\n\nFor most residential main gates, MS Steel with a good anti-rust primer and powder-coated finish is the practical choice. The best option depends on your city, exposure to weather, gate size, and design."
        : specificMaterialGuidance(trimmed) ?? replies.material,
      handoff: false,
      reason: "material_guidance",
    };
  }

  if (isFabricationTopic(trimmed)) {
    const [aiReply, galleryItems] = await Promise.all([
      getAiGuidance(trimmed, env, extraContext),
      fetchGalleryImages(detectGalleryCategory(trimmed), env, 5),
    ]);
    const baseReply = aiReply ?? getSpecificFabricationReply(trimmed, replies);
    const finalReply = appendGalleryImages(baseReply, galleryItems, detectLanguage(trimmed));
    return {
      mode: "AI Assistant",
      reply: finalReply,
      handoff: false,
      reason: aiReply ? "workers_ai_fabrication" : "fabrication_guidance",
    };
  }

  // ── Process / how-to guidance ──────────────────────────────────────────────
  if (isProcessTopic(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: replies.process,
      handoff: false,
      reason: "process_guidance",
    };
  }

  // ── Design style guidance — fetch matching gallery images ─────────────────
  if (isDesignStyleTopic(trimmed)) {
    const galleryCat = detectGalleryCategory(trimmed);
    const [aiReply, galleryItems] = await Promise.all([
      getAiGuidance(trimmed, env, extraContext),
      fetchGalleryImages(galleryCat, env, 5),
    ]);
    const baseReply = aiReply ?? replies.design;
    const finalReply = appendGalleryImages(baseReply, galleryItems, detectLanguage(trimmed));
    return {
      mode: "AI Assistant",
      reply: finalReply,
      handoff: false,
      reason: aiReply ? "workers_ai_design" : "design_guidance",
    };
  }

  // ── General on-topic (existing keyword match) ──────────────────────────────
  if (isOnTopic(trimmed)) {
    const galleryCat = detectGalleryCategory(trimmed);
    const [aiReply, galleryItems] = await Promise.all([
      getAiGuidance(trimmed, env, extraContext),
      galleryCat ? fetchGalleryImages(galleryCat, env, 4) : Promise.resolve([]),
    ]);
    const baseReply = aiReply ?? getFallbackGuidance(trimmed);
    const finalReply = appendGalleryImages(baseReply, galleryItems, detectLanguage(trimmed));
    return {
      mode: "AI Assistant",
      reply: finalReply,
      handoff: false,
      reason: aiReply ? "workers_ai" : "deterministic_guidance",
    };
  }

  // ── Off-topic / low confidence → clarify without unnecessary escalation ───
  return {
    mode: "AI Assistant",
    reply: "I can help with Get Estimates projects such as gates, doors, railings, stairs, pergolas, aluminum or glass work, interiors, drawings, materials, measurements, installation, and project preparation. Please rephrase your question with the project category and what you want to decide.",
    handoff: false,
    reason: "off_topic_or_low_confidence",
  };
}

// ---------------------------------------------------------------------------
// Payload extraction helpers (unchanged)
// ---------------------------------------------------------------------------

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
      "text", "body", "message", "messageText", "message_body",
      "message_text", "content", "last_message", "lastMessage",
    ]) ||
    pickFirstString(nestedMessage, [
      "text", "body", "messageText", "message_text", "message_body", "content",
    ]) ||
    pickFirstStringDeep(payload, [
      "text", "body", "messageText", "message_text", "message_body",
      "content", "last_message", "lastMessage",
    ]);

  const rawPhone =
    pickFirstString(record, [
      "phone", "phone_number", "phoneNumber", "mobile", "mobile_number",
      "mobileNumber", "wa_id", "whatsapp", "from", "from_phone",
      "subscriber_phone", "subscriber_id", "subscriberId", "recipient",
      "recipient_phone",
    ]) ||
    pickFirstString(nestedMessage, [
      "from", "phone", "phone_number", "phoneNumber", "mobile",
      "mobile_number", "wa_id",
    ]) ||
    pickFirstString(subscriber, [
      "phone", "phone_number", "phoneNumber", "mobile", "mobile_number",
      "mobileNumber", "whatsapp", "wa_id", "subscriber_id", "subscriberId",
    ]) ||
    pickFirstStringDeep(payload, [
      "phone", "phone_number", "phoneNumber", "mobile", "mobile_number",
      "mobileNumber", "wa_id", "whatsapp", "from", "from_phone",
      "subscriber_phone", "subscriber_id", "subscriberId", "recipient_phone",
    ]);

  const subscriberId =
    pickFirstString(record, ["subscriberId", "subscriber_id", "contactId"]) ||
    pickFirstString(subscriber, ["id", "subscriberId", "subscriber_id"]) ||
    pickFirstStringDeep(payload, [
      "subscriberId", "subscriber_id", "contactId", "contact_id", "subscriber_id",
    ]);

  const providerMessageId =
    pickFirstString(record, [
      "messageId", "message_id", "whatsappMessageId", "whatsapp_message_id",
      "wamid",
    ]) ||
    pickFirstString(nestedMessage, [
      "messageId", "message_id", "whatsappMessageId", "whatsapp_message_id",
      "wamid", "id",
    ]);

  const phone = rawPhone || derivePhoneFromSubscriberId(subscriberId);

  return { text, phone, subscriberId, providerMessageId };
}

// ---------------------------------------------------------------------------
// WhatChimp delivery helpers (unchanged)
// ---------------------------------------------------------------------------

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
    headers: { "content-type": "application/x-www-form-urlencoded" },
    signal: AbortSignal.timeout(8_000),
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
    sent: providerAccepted(response.ok, (() => { try { return JSON.parse(responseText); } catch { return null; } })()),
    status: response.status,
    whatChimpStatus,
    whatChimpMessage,
    response: responseText.slice(0, 500),
  };
}

async function mirrorWhatChimpConversation(
  env: Env,
  event: {
    rawBody: string;
    contactIdentity: string;
    providerMessageId: string;
    inboundText: string;
    outboundText: string;
    chatId: string;
    ticketId: string;
    mode: ChatDecision["mode"];
    handoff: boolean;
    deliveryStatus: string;
    phoneNumber: string;
  },
) {
  const endpoint = normalizeText(env.WHATCHIMP_CONVERSATION_INGRESS_URL);
  const secret = normalizeText(env.WHATCHIMP_WEBHOOK_SECRET);
  if (!endpoint || !secret) {
    return { synced: false, skipped: "missing_conversation_sync_config" };
  }
  if (!event.contactIdentity) {
    return { synced: false, skipped: "missing_contact_identity" };
  }

  const [contactKey, fallbackEventId] = await Promise.all([
    hmacSha256Hex(secret, event.contactIdentity),
    sha256Hex(event.rawBody),
  ]);
  const body = JSON.stringify({
    contactKey,
    eventId: event.providerMessageId || fallbackEventId,
    providerMessageId: event.providerMessageId,
    inboundText: event.inboundText,
    outboundText: event.outboundText,
    chatId: event.chatId,
    ticketId: event.ticketId,
    mode: event.mode,
    handoff: event.handoff,
    deliveryStatus: event.deliveryStatus,
    phoneNumber: normalizeCustomerPhone(event.phoneNumber),
  });
  const timestamp = String(Date.now());
  const signature = await hmacSha256Hex(secret, `${timestamp}.${body}`);

  try {
    const response = await fetch(endpoint, {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-get-estimates-timestamp": timestamp,
        "x-get-estimates-signature": `sha256=${signature}`,
      },
      body,
      signal: AbortSignal.timeout(8_000),
    });
    const responseText = await response.text().catch(() => "");
    return {
      synced: response.ok,
      status: response.status,
      response: responseText.slice(0, 300),
    };
  } catch (error) {
    return {
      synced: false,
      error: error instanceof Error ? error.message.slice(0, 180) : "sync_failed",
    };
  }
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
        headers: { "content-type": "application/x-www-form-urlencoded" },
        signal: AbortSignal.timeout(8_000),
        body,
      });
      const responseText = await response.text().catch(() => "");

      return {
        teamMemberId,
        assigned: providerAccepted(response.ok, (() => { try { return JSON.parse(responseText); } catch { return null; } })()),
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
      headers: { "cache-control": "public, max-age=2592000" },
    }),
  );
  return true;
}

// ---------------------------------------------------------------------------
// Request handlers
// ---------------------------------------------------------------------------

async function botStateRequest(env: Env, payload: Record<string, unknown>): Promise<Record<string, unknown>> {
  const endpoint = normalizeText(env.WHATCHIMP_CONVERSATION_INGRESS_URL);
  const secret = normalizeText(env.WHATCHIMP_WEBHOOK_SECRET);
  if (!endpoint || !secret) throw new Error("missing_bot_state_config");
  const body = JSON.stringify(payload);
  const timestamp = String(Date.now());
  const signature = await hmacSha256Hex(secret, `${timestamp}.${body}`);
  const response = await fetch(endpoint, {method: "POST", headers: {
    "content-type": "application/json", "x-get-estimates-timestamp": timestamp,
    "x-get-estimates-signature": `sha256=${signature}`,
  }, body, signal: AbortSignal.timeout(8_000)});
  const result = await response.json() as Record<string, unknown>;
  if (!response.ok || result.ok !== true) throw new Error("bot_state_unavailable");
  return result;
}

async function handleStatefulWhatChimp(payload: unknown, incoming: ReturnType<typeof extractWebhookMessage>, env: Env): Promise<Response> {
  const record = payload && typeof payload === "object" ? payload as Record<string, unknown> : {};
  const eventType = String(record.event ?? record.event_type ?? record.type ?? "").toLowerCase();
  if (record.is_echo === true || record.from_me === true || record.direction === "outbound" || /status|delivery|read|sent|outgoing/.test(eventType)) {
    return jsonResponse({ok: true, ignored: "non_customer_event"});
  }
  const phone = normalizeCustomerPhone(incoming.phone);
  if (!/^\d{10,15}$/.test(phone) || !incoming.providerMessageId) {
    return jsonResponse({ok: false, error: "customer_phone_and_message_id_required"}, {status: 422});
  }
  const contactIdentity = incoming.subscriberId || phone;
  const contactKey = await hmacSha256Hex(env.WHATCHIMP_WEBHOOK_SECRET!, contactIdentity);
  const context = {contactKey, eventId: incoming.providerMessageId};
  const attachments = ["media_url", "image_url", "document_url", "audio_url", "attachment_url"]
    .map(key => pickFirstStringDeep(payload, [key])).filter(value => /^https:\/\//.test(value));
  let prepared: Record<string, unknown>;
  try {
    prepared = await botStateRequest(env, {action: "bot_prepare", ...context, phoneNumber: phone, inboundText: incoming.text, attachments, leadIntake: true});
  } catch {
    return jsonResponse({ok: false, error: "bot_state_unavailable"}, {status: 503});
  }
  if (prepared.duplicate || prepared.suppressed) return jsonResponse({ok: true, duplicate: !!prepared.duplicate, suppressed: !!prepared.suppressed});
  const decision: ChatDecision = {mode: prepared.handoff ? "Support Team" : "AI Assistant", reply: String(prepared.reply || ""), handoff: prepared.handoff === true, reason: String(prepared.reason || "")};
  let assigned = false;
  if (decision.handoff) {
    try { assigned = (await assignWhatChimpSupportTeam(env, incoming, decision)).assigned; }
    catch { /* Saved queue remains visible to staff. Never claim assigned. */ }
  }
  let claim: Record<string, unknown>;
  try {
    claim = await botStateRequest(env, {action: "bot_delivery_claim", ...context, token: prepared.token, assigned, assignedMemberId: assigned ? env.WHATCHIMP_SUPPORT_TEAM_MEMBER_IDS : ""});
  } catch { return jsonResponse({ok: false, error: "delivery_claim_unavailable"}, {status: 503}); }
  if (claim.duplicate) return jsonResponse({ok: true, duplicate: true});
  decision.reply = String(claim.reply || "");
  let delivered = false;
  try { delivered = (await sendWhatChimpReply(env, incoming, decision)).sent; } catch { /* Reconcile ambiguous delivery with staff, never blindly resend. */ }
  try {
    await botStateRequest(env, {action: "bot_complete", ...context, token: prepared.token, delivered});
  } catch {
    console.error(JSON.stringify({event: "whatchimp_bot_completion_pending", eventKey: await sha256Hex(incoming.providerMessageId)}));
  }
  console.log(JSON.stringify({event: "whatchimp_bot_v2_processed", handoff: decision.handoff, assigned, delivered}));
  return jsonResponse({ok: true, handoff: decision.handoff, assigned, delivered});
}

async function handleWhatChimpWebhook(request: Request, env: Env) {
  const rawBody = await request.text();
  if (new TextEncoder().encode(rawBody).byteLength > MAX_WEBHOOK_BODY_BYTES) {
    return jsonResponse({ ok: false, error: "payload_too_large" }, { status: 413 });
  }
  if (!(await verifyWhatChimpWebhook(request, rawBody, env))) {
    return jsonResponse({ ok: false, error: "invalid_webhook_signature" }, { status: 401 });
  }
  let payload: unknown;
  try { payload = JSON.parse(rawBody); } catch { return jsonResponse({ok:false,error:"invalid_json"},{status:400}); }
  const incoming = extractWebhookMessage(payload);
  if (env.WHATCHIMP_FLOW_VERSION === "2") return handleStatefulWhatChimp(payload, incoming, env);
  const decision = await decideReply(incoming.text, env);
  const chatId = buildChatId(incoming.subscriberId || incoming.phone || "whatchimp");
  const ticketId = decision.handoff ? buildTicketId(chatId) : "";
  const ui = buildChatUiCard(decision);
  if (ticketId) {
    decision.reply = `${decision.reply}\n\nChat ID: ${chatId}\nSupport ticket: ${ticketId}`;
  }
  const firstContact = await isFirstWhatChimpContact(incoming);
  // Do not prepend a welcome to the customer's first real question. It makes
  // pricing and support responses look unrelated. A welcome is useful only
  // when the first message is itself a greeting.
  if (firstContact && (isGreeting(incoming.text) || !incoming.text)) {
    decision.reply = withFirstTimeWelcome(decision.reply, incoming.text);
    decision.reason = `first_contact_${decision.reason}`;
  }
  const assignment = await assignWhatChimpSupportTeam(env, incoming, decision);
  const delivery = await sendWhatChimpReply(env, incoming, decision);
  const conversationSync = await mirrorWhatChimpConversation(env, {
    rawBody,
    contactIdentity: incoming.subscriberId || incoming.phone,
    providerMessageId: incoming.providerMessageId,
    inboundText: incoming.text,
    outboundText: decision.reply,
    chatId,
    ticketId,
    mode: decision.mode,
    handoff: decision.handoff,
    deliveryStatus: delivery.sent ? "accepted" : "failed",
    phoneNumber: incoming.phone,
  });

  console.log(
    JSON.stringify({
      event: "whatchimp_webhook_processed",
      hasText: Boolean(incoming.text),
      hasPhone: Boolean(incoming.phone),
      hasSubscriberId: Boolean(incoming.subscriberId),
      mode: decision.mode,
      handoff: decision.handoff,
      reason: decision.reason,
      chatId,
      ticketId,
      firstContact,
      assignment,
      delivery,
      conversationSync,
    }),
  );

  return jsonResponse({
    ok: true,
    mode: decision.mode,
    handoff: decision.handoff,
    reason: decision.reason,
    reply: decision.reply,
    chatId,
    ticketId: ticketId || null,
    ui,
    firstContact,
    assignment,
    delivery,
    conversationSync,
  });
}

async function handleChatApi(request: Request, env: Env) {
  const contentLength = Number(request.headers.get("content-length") ?? 0);
  if (contentLength > MAX_CHAT_BODY_BYTES) {
    return jsonResponse({ ok: false, error: "payload_too_large" }, { status: 413 });
  }
  const payload = (await request.json().catch(() => ({}))) as {
    userMessage?: unknown;
    message?: unknown;
    history?: ChatMessage[];
    extraContext?: unknown;
    sessionId?: unknown;
    chatId?: unknown;
    customerContext?: unknown;
  };
  const message = normalizeText(payload.userMessage) || normalizeText(payload.message);
  const extraContext = normalizeText(payload.extraContext);
  if (message.length > 2000 || extraContext.length > 2500) {
    return jsonResponse({ ok: false, error: "input_too_large" }, { status: 413 });
  }
  if (Array.isArray(payload.history) && payload.history.length > 8) {
    payload.history = payload.history.slice(-8);
  }
  const decision = await decideReply(message, env, extraContext);
  const chatId = buildChatId(normalizeText(payload.chatId) || normalizeText(payload.sessionId));
  const ticketId = decision.handoff ? buildTicketId(chatId) : "";
  const ui = buildChatUiCard(decision);
  const firstContact =
    !Array.isArray(payload.history) || payload.history.length === 0;
  if (firstContact && (isGreeting(message) || !message)) {
    decision.reply = withFirstTimeWelcome(decision.reply, message);
    decision.reason = `first_contact_${decision.reason}`;
  }

  return jsonResponse({
    reply: decision.reply,
    mode: decision.mode,
    handoff: decision.handoff,
    reason: decision.reason,
    firstContact,
    chatId,
    ticketId: ticketId || null,
    ui,
    context: {
      lastIntent: decision.reason,
      lastMessage: message.slice(0, 500),
      knownCustomerContext: payload.customerContext ?? null,
    },
  });
}

// ---------------------------------------------------------------------------
// Worker entrypoint
// ---------------------------------------------------------------------------

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, {
        headers: {
          "access-control-allow-methods": "GET,POST,OPTIONS",
          "access-control-allow-headers": "content-type,authorization",
          ...(request.headers.get("origin") && allowedOrigin(request.headers.get("origin") ?? "", env)
            ? {
                "access-control-allow-origin": request.headers.get("origin") ?? "",
                vary: "Origin",
              }
            : {}),
        },
      });
    }

    if (url.pathname === "/health") {
      return withCors(
        jsonResponse({ok: true, service: "get-estimates-whatchimp-bot"}),
        request,
        env,
      );
    }

    if (url.pathname === "/whatchimp/webhook" && request.method === "POST") {
      const limited = await enforceWorkerRateLimit(
        request,
        env,
        "webhook",
        120,
      );
      if (limited) return limited;
      return withCors(await handleWhatChimpWebhook(request, env), request, env);
    }

    if (url.pathname === "/api/chat" && request.method === "POST") {
      if (!allowedOrigin(request.headers.get("origin") ?? "", env)) {
        return jsonResponse({ ok: false, error: "origin_not_allowed" }, { status: 403 });
      }
      const limited = await enforceWorkerRateLimit(
        request,
        env,
        "chat",
        parsePositiveInt(env.CHAT_RATE_LIMIT_PER_MINUTE, DEFAULT_CHAT_RATE_LIMIT_PER_MINUTE),
      );
      if (limited) return limited;
      return withCors(await handleChatApi(request, env), request, env);
    }

    return withCors(
      jsonResponse(
        {
          ok: false,
          error: "not_found",
          routes: ["/health", "/api/chat", "/whatchimp/webhook"],
        },
        {status: 404},
      ),
      request,
      env,
    );
  },
};
