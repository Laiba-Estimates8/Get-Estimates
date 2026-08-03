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

const JSON_HEADERS = {
  "content-type": "application/json; charset=utf-8",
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
];

const UNCLEAR_PATTERNS = [
  /\bnot understand\b/i,
  /\bdon'?t understand\b/i,
  /\bconfus/i,
  /\bunclear\b/i,
  /\bwrong\b/i,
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
];

function jsonResponse(body: unknown, init: ResponseInit = {}) {
  return new Response(JSON.stringify(body), {
    ...init,
    headers: {
      ...JSON_HEADERS,
      ...(init.headers ?? {}),
    },
  });
}

function normalizeText(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function includesPattern(message: string, patterns: RegExp[]) {
  return patterns.some((pattern) => pattern.test(message));
}

function withFirstTimeWelcome(reply: string): string {
  const trimmedReply = reply.trim();
  if (!trimmedReply || trimmedReply === WELCOME_REPLY) return WELCOME_REPLY;
  return `${WELCOME_REPLY}\n\n${trimmedReply}`;
}

function isGreeting(message: string) {
  return /^(hi|hello|hey|salam|assalam|help|thanks?|thank you|ok|okay)\b/i.test(
    message.trim(),
  );
}

function isOnTopic(message: string) {
  const text = message.toLowerCase();
  return TOPIC_KEYWORDS.some((keyword) => text.includes(keyword));
}

function getFallbackGuidance(message: string): string {
  const text = message.toLowerCase();

  if (isGreeting(text)) return WELCOME_REPLY;

  if (text.includes("measurement") || text.includes("size") || text.includes("sqft")) {
    return "Please share the category, width, height, material preference, city, and any design reference. I can help organize these details, and the Support Team will confirm the real price.";
  }

  if (text.includes("kitchen") || text.includes("cabinet")) {
    return "For kitchen cabinets, please share your kitchen size, cabinet layout, material preference, hardware preference, and city. I can guide the checklist; the Support Team will confirm the real price.";
  }

  if (text.includes("ceiling")) {
    return "For ceiling work, please share room size, ceiling type, lighting needs, design reference, and city. I can guide the estimate steps; the Support Team will confirm the real price.";
  }

  if (
    text.includes("living room") ||
    text.includes("bedroom") ||
    text.includes("bathroom") ||
    text.includes("dining") ||
    text.includes("office") ||
    text.includes("room design")
  ) {
    return "I can help plan this space. Please share the style you prefer, such as Modern, Luxury, Minimal, Classic, or Warm wood. If you know the room size, city, timeline, and any reference image, I can organize the details; the Support Team will confirm the real price.";
  }

  if (
    text.includes("modern") ||
    text.includes("luxury") ||
    text.includes("minimal") ||
    text.includes("classic") ||
    text.includes("warm wood") ||
    text.includes("style")
  ) {
    return "Great choice. Please share the space or category you want in this style, like ceiling, kitchen cabinets, wardrobe, gate, door, safety grill, or room design. If you have measurements, city, and a reference image, I can organize the request; the Support Team will confirm the real price.";
  }

  if (text.includes("gate") || text.includes("door") || text.includes("grill")) {
    return "Please share width, height, material, design reference, finish, and city. I can help prepare the request, and the Support Team will give the confirmed price.";
  }

  if (isOnTopic(text)) {
    return "I can help collect your project details and explain the estimate process. Please share the category, measurements, material preference, design reference, city, and timeline. The Support Team will confirm the real price.";
  }

  return SUPPORT_HANDOFF_REPLY;
}

async function getAiGuidance(message: string, env: Env): Promise<string | null> {
  if (!env.AI) return null;

  const prompt = [
    "You are the Get Estimates AI Assistant.",
    "You support homeowners with project estimate preparation.",
    "Never give exact, final, confirmed, or real prices.",
    "If exact price is requested, say the Support Team will confirm.",
    "Ask for category, measurements, material, city, design reference, and timeline when useful.",
    `Customer message: ${message}`,
  ].join("\n");

  try {
    const result = await env.AI.run("@cf/meta/llama-3.1-8b-instruct", {
      messages: [
        {
          role: "system",
          content:
            "Follow Get Estimates policy. AI Assistant gives guidance only. Support Team gives real prices.",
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

async function decideReply(message: string, env: Env): Promise<ChatDecision> {
  const trimmed = message.trim();

  if (!trimmed) {
    return {
      mode: "Support Team",
      reply: SUPPORT_HANDOFF_REPLY,
      handoff: true,
      reason: "empty_message",
    };
  }

  if (includesPattern(trimmed, PRICE_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: PRICE_HANDOFF_REPLY,
      handoff: true,
      reason: "real_price_requested",
    };
  }

  if (includesPattern(trimmed, HUMAN_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: "Sure. Please talk to our Support Team so they can review your request and guide you personally.",
      handoff: true,
      reason: "human_requested",
    };
  }

  if (includesPattern(trimmed, UNCLEAR_PATTERNS)) {
    return {
      mode: "Support Team",
      reply: SUPPORT_HANDOFF_REPLY,
      handoff: true,
      reason: "understanding_failed",
    };
  }

  if (isGreeting(trimmed)) {
    return {
      mode: "AI Assistant",
      reply: WELCOME_REPLY,
      handoff: false,
      reason: "greeting",
    };
  }

  if (!isGreeting(trimmed) && !isOnTopic(trimmed)) {
    return {
      mode: "Support Team",
      reply: SUPPORT_HANDOFF_REPLY,
      handoff: true,
      reason: "off_topic_or_low_confidence",
    };
  }

  const aiReply = await getAiGuidance(trimmed, env);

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
    decision.reply = withFirstTimeWelcome(decision.reply);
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
  };
  const message = normalizeText(payload.userMessage) || normalizeText(payload.message);
  const decision = await decideReply(message, env);
  const firstContact =
    !Array.isArray(payload.history) || payload.history.length === 0;
  if (firstContact) {
    decision.reply = withFirstTimeWelcome(decision.reply);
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
