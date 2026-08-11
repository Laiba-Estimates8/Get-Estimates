export interface Env {
  AI?: Ai;
  APP_ENV?: string;
  SUPPORT_TEAM_LABEL?: string;
  WHATCHIMP_API_TOKEN?: string;
  WHATCHIMP_ASSIGN_TEAM_MEMBER_URL?: string;
  WHATCHIMP_PHONE_NUMBER_ID?: string;
  WHATCHIMP_SEND_URL?: string;
  WHATCHIMP_SUPPORT_TEAM_MEMBER_IDS?: string;
  FIREBASE_PROJECT_ID?: string;
  FIREBASE_WEB_API_KEY?: string;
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

// ---------------------------------------------------------------------------
// Constants
// ---------------------------------------------------------------------------

const JSON_HEADERS = {
  "content-type": "application/json; charset=utf-8",
  "access-control-allow-origin": "*",
  "access-control-allow-methods": "GET,POST,OPTIONS",
  "access-control-allow-headers": "content-type,authorization",
};

const DEFAULT_FIREBASE_PROJECT_ID = "get-estimates-pk";
const DEFAULT_FIREBASE_WEB_API_KEY = "AIzaSyBX7GXW_JgTvpFjNcbnLi0OTCQGdozXJgM";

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
  "For exact prices, cost estimates, or custom quotations, our Support Team handles all requests through our official Get Estimates app & web portal flow.\n\nHere is how to get your confirmed estimate:\n\n📱 1. Go to our Get Estimates App or website portal\n🔑 2. Sign Up or Sign In to your account\n📝 3. Submit your project details (Category, Dimensions, Material preference, City & Design/Drawing reference)\n📏 4. Site Visit & Measurement verification by our team\n📞 5. Receive your verified fabricator quotation & detailed price breakdown directly from our Support Team!\n\nWould you like me to connect you with our Support Team right now?";

const SUPPORT_HANDOFF_REPLY =
  "I want to make sure you get the right help! For exact quotations and design support, please connect with our Support Team:\n\n📱 1. Open / Download the Get Estimates App or visit our website portal\n🔑 2. Sign Up or Sign In to your account\n📝 3. Submit your project details & requirements\n📞 4. Our Support Team will review your specifications and provide your confirmed quotation.";

const INTERIOR_HANDOFF_REPLY =
  "Interior designing projects require a detailed consultation with our design team. Please talk to our Support Team — they will review your space, style preferences, and budget to create a personalised plan for you.";

const WELCOME_REPLY =
  "Welcome to Get Estimates! 👋\n\nI can help you with:\n💰 Price guidance (Main Gate, Railing, Staircase, Pergola & more)\n🚪 Fabrication advice\n🏗️ Material recommendations (MS Steel, GI, Aluminum, Glass, WPC)\n📐 Design styles (Modern, Minimalist, Spanish, Victorian, Luxury)\n⏱️ Project process & timelines\n📄 What drawings/documents are required\n📞 Connecting you with our Support Team for exact quotes\n\nHow can I help you today?";

// ---------------------------------------------------------------------------
// Pattern matchers
// ---------------------------------------------------------------------------

/** All price / cost / quote mentions → Support Team, no exceptions. */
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
  "konsa material", "kaunsa material", "best material",
  "کونسا مٹیریل", "مٹیریل", "اسٹیل", "شیشہ کی قسم",
];

/** Process / how-to / ordering keywords. */
const PROCESS_KEYWORDS = [
  "how to order", "how do i order", "place order", "order process",
  "drawing", "drawings required", "autocad", "cad file", "elevation",
  "site measurement", "measurement visit", "measurement process",
  "design approval", "approval process",
  "how long", "delivery time", "manufacturing time", "production time",
  "installation process", "how is it installed",
  "payment schedule", "advance payment", "payment terms",
  "warranty", "guarantee", "after sale",
  "procedure", "steps to",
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
    /\b(assalam|salam|kia|kya|kiya|mujhe|mujhy|mera|meri|mere|hum|ham|aap|ap|apka|apki|batao|batain|chahiye|chaiye|chahta|chahti|kitna|kitni|kitne|qeemat|keemat|paisa|paise|rate|naqsha|naksha|ghar|gahr|makaan|makan|kamra|chhat|darwaza|khirki|madad|rahnamai|andaza|banwana|karwana|seerhian|seerhi|lohay|lohe|welding|fabrication|pergola|railing|staircase|powder|coating|material)\b/i.test(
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
        "قیمت، لاگت اور کنفرم کوٹیشن کے لیے ہماری سپورٹ ٹیم آفیشل ایپ اور پورٹل کے ذریعے پورا عمل مکمل کرتی ہے۔ کنفرم کوٹیشن حاصل کرنے کا طریقہ یہ ہے:\n\n📱 1۔ ہماری Get Estimates ایپ کھولیں یا ویب سائٹ پورٹل پر جائیں\n🔑 2۔ اپنا اکاؤنٹ سائن اپ (Sign Up) یا سائن ان (Sign In) کریں\n📝 3۔ پروجیکٹ کی تفصیلات جمع کروائیں (کیٹیگری، پیمائش، مٹیریل، شہر اور ڈیزائن ڈرائنگ)\n📏 4۔ ہماری ٹیم کی جانب سے سائٹ وزٹ اور پیمائش کی تصدیق\n📞 5۔ سپورٹ ٹیم اور تصدیق شدہ فیبریکیٹرز سے کنفرم کوٹیشن اور مکمل بریک ڈاؤن حاصل کریں!\n\nکیا آپ چاہتے ہیں کہ میں آپ کو ابھی سپورٹ ٹیم سے جوڑ دوں؟",
      supportHandoff:
        "برائے مہربانی کوٹیشن اور رہنمائی کے لیے ہمارے آفیشل عمل پر عمل کریں:\n\n📱 1۔ Get Estimates ایپ کھولیں یا ویب سائٹ پورٹل پر جائیں\n🔑 2۔ اکاؤنٹ سائن اپ / سائن ان کریں\n📝 3۔ پروجیکٹ تفصیلات جمع کروائیں\n📞 4۔ ہماری سپورٹ ٹیم جائزہ لے کر کنفرم رقم بتائے گی۔",
      humanHandoff:
        "جی ضرور۔ براہِ کرم سپورٹ ٹیم سے بات کریں، وہ آپ کی درخواست خود دیکھ کر رہنمائی کریں گے۔",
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
        "Exact prices, cost estimates aur custom quotes ke liye hamari Support Team official app/portal flow ke zariye complete process karti hai. Confirmed estimate hasil karne ka tareeqah ye hai:\n\n📱 1. Hamari Get Estimates App open karein ya website portal par jayein\n🔑 2. Apna account Sign Up ya Sign In karein\n📝 3. Project details submit karein (Category, Dimensions, Material, City & Design/Drawing reference)\n📏 4. Hamari team ki taraf se Site Visit & Measurement\n📞 5. Support Team aur verified fabricators se confirmed quotation & detailed breakdown hasil karein!\n\nKya aap chahte hain ke main aapko abhi Support Team se connect kar doon?",
      supportHandoff:
        "Sahi help aur verified quote ke liye hamare official app/portal flow ko follow karein:\n\n📱 1. Get Estimates App open karein ya website portal par jayein\n🔑 2. Account Sign Up / Sign In karein\n📝 3. Project details submit karein\n📞 4. Hamari Support Team review karke confirmed quote share karegi.",
      humanHandoff:
        "Bilkul. Please Support Team se baat karein, woh aapki request personally review karke guide karenge.",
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
      "Sure. Please talk to our Support Team so they can review your request and guide you personally.",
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
  return MATERIAL_KEYWORDS.some((kw) => text.includes(kw));
}

function isProcessTopic(message: string): boolean {
  const text = message.toLowerCase();
  return PROCESS_KEYWORDS.some((kw) => text.includes(kw));
}

function isDesignStyleTopic(message: string): boolean {
  const text = message.toLowerCase();
  return DESIGN_STYLE_KEYWORDS.some((kw) => text.includes(kw));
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
    "You are the Get Estimates AI Assistant for a fabrication marketplace in Pakistan.",
    "You help customers with Main Gate, Railing, Staircase, Steel Pergola, Aluminum Works, Glass Works, and general fabrication guidance.",
    "You also guide customers on design styles (Modern, Minimalist, Spanish, Victorian, Luxury Villa), materials (MS Steel, GI Steel, SS 304, SS 316, Aluminum, Tempered Glass, WPC, ACP), and the project process (ordering, drawings, timeline, installation, payment, warranty).",
    "STRICT RULE: Never give any price, price range, cost estimate, rate, or budget figure. All pricing is handled by the Support Team only via our official App & Portal flow.",
    "STRICT RULE: Never discuss interior designing — always tell the customer that interior designing is handled by the Support Team.",
    "When a customer asks for prices or estimation, direct them to our Support Team and explain the complete flow: (1) Open Get Estimates App or website portal, (2) Sign Up or Sign In, (3) Submit project details (category, dimensions, material, city, design reference/drawing), (4) Site visit & measurement, (5) Receive confirmed quotation from Support Team & verified fabricators.",
    "When a customer mentions a fabrication category, ask for: city, dimensions (width × height or area or RFT), material preference, finish preference, and design reference or drawing.",
    "After collecting details, guide the customer to share them with the Support Team for a confirmed quotation.",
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
    const result = await env.AI.run("@cf/meta/llama-3.1-8b-instruct", {
      messages: [
        {
          role: "system",
          content:
            "Follow Get Estimates policy strictly. Give fabrication guidance, material guidance, process guidance, and design style guidance only. Never give prices or discuss interior designing — both go to the Support Team. Always reply in the same language/script the customer used.",
        },
        { role: "user", content: prompt },
      ],
      max_tokens: 280,
    });

    const response = result as { response?: string };
    const generated = normalizeText(response.response);
    if (!generated) return null;

    // Treat the model as advisory: discard any answer that breaks the product
    // policy so the deterministic Support Team fallback can take over.
    if (
      includesPattern(generated, PRICE_PATTERNS) ||
      includesPattern(generated, INTERIOR_PATTERNS) ||
      includesPattern(generated, ARCHITECTURE_PATTERNS)
    ) {
      return null;
    }
    return generated;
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
      mode: "Support Team",
      reply: replies.supportHandoff,
      handoff: true,
      reason: "empty_message",
    };
  }

  // ── Price / quote / budget → always Support Team ───────────────────────────
  if (includesPattern(trimmed, PRICE_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.priceHandoff,
      handoff: true,
      reason: "real_price_requested",
    };
  }

  // ── Interior designing → always Support Team ───────────────────────────────
  if (includesPattern(trimmed, ARCHITECTURE_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.interiorHandoff,
      handoff: true,
      reason: "architecture_consultation",
    };
  }

  if (includesPattern(trimmed, INTERIOR_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.interiorHandoff,
      handoff: true,
      reason: "interior_designing",
    };
  }

  // ── Commercial / complex project → always Support Team ────────────────────
  if (includesPattern(trimmed, COMMERCIAL_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: replies.commercialHandoff,
      handoff: true,
      reason: "commercial_or_complex",
    };
  }

  // ── Human / support agent requested ───────────────────────────────────────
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
      mode: "Support Team",
      reply: replies.supportHandoff,
      handoff: true,
      reason: "understanding_failed",
    };
  }

  // ── Greeting ───────────────────────────────────────────────────────────────
  if (isGreeting(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: replies.welcome,
      handoff: false,
      reason: "greeting",
    };
  }

  // ── Fabrication category topic (Main Gate, Railing, Staircase, etc.) ──────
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

  // ── Material guidance ──────────────────────────────────────────────────────
  if (isMaterialTopic(trimmed)) {
    const aiReply = await getAiGuidance(trimmed, env, extraContext);
    return {
      mode: "AI Assistant",
      reply: aiReply ?? replies.material,
      handoff: false,
      reason: aiReply ? "workers_ai_material" : "material_guidance",
    };
  }

  // ── Process / how-to guidance ──────────────────────────────────────────────
  if (isProcessTopic(trimmed)) {
    const aiReply = await getAiGuidance(trimmed, env, extraContext);
    return {
      mode: "AI Assistant",
      reply: aiReply ?? replies.process,
      handoff: false,
      reason: aiReply ? "workers_ai_process" : "process_guidance",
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

  // ── Off-topic / low confidence → Support Team ─────────────────────────────
  return {
    mode: "Support Team",
    reply: replies.supportHandoff,
    handoff: true,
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

  const phone = rawPhone || derivePhoneFromSubscriberId(subscriberId);

  return { text, phone, subscriberId };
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
        headers: { "content-type": "application/x-www-form-urlencoded" },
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
      headers: { "cache-control": "public, max-age=2592000" },
    }),
  );
  return true;
}

// ---------------------------------------------------------------------------
// Request handlers
// ---------------------------------------------------------------------------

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

// ---------------------------------------------------------------------------
// Worker entrypoint
// ---------------------------------------------------------------------------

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
