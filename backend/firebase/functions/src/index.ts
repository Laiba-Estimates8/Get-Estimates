/**
 * Sends FCM push when a document is created in `notifications/{id}`.
 * Expects `users/{targetUserId}` to store device tokens in `fcmTokens` (array of strings)
 * or legacy `fcmToken` (single string) — matches homeowner app NotificationService.
 */
import * as admin from "firebase-admin";
import {createHash} from "node:crypto";
import {logger} from "firebase-functions";
import {defineSecret} from "firebase-functions/params";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {onRequest} from "firebase-functions/v2/https";
export {codebaseMemoryProxy} from "./codebase_memory_proxy";

admin.initializeApp();

export {cleanupOrphanDesignerKycUploads} from "./designer_kyc_upload_cleanup";

export {
  syncDesignerPublicProjectionFromUser,
  syncDesignerPublicProjectionFromVerification,
} from "./designer_public_projection";

import {enrichBidProjectTaxonomyOnWrite, backfillAllBidProjectTaxonomy} from "./bid_project_taxonomy_enrich";
import {listFabricatorOpenBidProjects} from "./fabricator_bid_marketplace";
import {submitFabricatorPublicReview} from "./fabricator_public_review";
import {
  syncFabricatorPublicProjectionFromUser,
  syncFabricatorPublicProjectionFromVerification,
} from "./fabricator_public_projection";
import {
  getFabricatorBidProjectContext,
  getFabricatorBidChatMessages,
  getHomeownerBidChatContext,
  getHomeownerBidChatMessages,
  listFabricatorSubmittedBidProjects,
  listHomeownerBidProjects,
  sendHomeownerBidChatMessage,
  sendFabricatorBidChatMessage,
  submitFabricatorBid,
} from "./fabricator_bid_submission";
import {
  ensureFabricatorSupportThread,
  getFabricatorSupportThread,
  sendFabricatorSupportMessage,
} from "./fabricator_support";
import {
  ensureHomeownerSupportThread,
  getHomeownerSupportThread,
  persistHomeownerSupportAiReply,
  persistHomeownerSupportFallbackAiReply,
  sendHomeownerSupportMessage,
} from "./homeowner_support";
import {
  backfillFabricatorSubscriptionRecords,
  ensureFabricatorSubscriptionRecord,
  reviewFabricatorSubscriptionPaymentRequest,
  submitFabricatorSubscriptionPaymentRequest,
  syncFabricatorSubscriptionSeedFromUser,
  syncFabricatorSubscriptionPublicMirror,
} from "./fabricator_subscription";
import {resolveOtpAuthResult} from "./otp_auth";
import {onThumbnailCreated} from "./thumbnail_url_stamp";
import {
  backfillInspirationFeed,
  listInspirationFeed,
  syncInspirationFeedFromGallery,
  syncInspirationFeedFromProduct,
} from "./inspiration_feed";
import {requestHybridOtp, verifyHybridOtp} from "./whatsapp_otp";
import {
  cleanupDeletedStoryMedia,
  cleanupExpiredStories,
  notifyOnStoryReaction,
  notifyOnStoryReply,
} from "./stories";
import {cleanupScheduledAccountDeletions} from "./account_deletion";
import {sendMonthlyEmployeeSalaryReports} from "./monthly_employee_reports";
import {
  reviewHomeownerPurchaseOrder,
  submitHomeownerPurchaseOrder,
} from "./homeowner_purchase_orders";
import {
  getSupportWhatsAppCapabilities,
  sendSupportWhatsAppMessage,
} from "./support_whatsapp";
import {whatchimpConversationIngress} from "./whatchimp_conversation_ingress";
import {
  getWhatChimpOperationsSnapshot,
  runWhatChimpSubscriberAction,
  sendWhatChimpSupportMessage,
} from "./whatchimp_operations";

export {
  enrichBidProjectTaxonomyOnWrite,
  backfillFabricatorSubscriptionRecords,
  ensureFabricatorSupportThread,
  ensureFabricatorSubscriptionRecord,
  ensureHomeownerSupportThread,
  getFabricatorBidChatMessages,
  getFabricatorBidProjectContext,
  getHomeownerBidChatContext,
  getHomeownerBidChatMessages,
  getHomeownerSupportThread,
  listFabricatorSubmittedBidProjects,
  listHomeownerBidProjects,
  getFabricatorSupportThread,
  listFabricatorOpenBidProjects,
  onThumbnailCreated,
  backfillInspirationFeed,
  listInspirationFeed,
  syncInspirationFeedFromGallery,
  syncInspirationFeedFromProduct,
  notifyOnStoryReaction,
  notifyOnStoryReply,
  persistHomeownerSupportAiReply,
  persistHomeownerSupportFallbackAiReply,
  requestHybridOtp,
  resolveOtpAuthResult,
  sendHomeownerSupportMessage,
  sendHomeownerBidChatMessage,
  sendFabricatorBidChatMessage,
  sendFabricatorSupportMessage,
  submitFabricatorBid,
  submitFabricatorSubscriptionPaymentRequest,
  submitFabricatorPublicReview,
  syncFabricatorPublicProjectionFromUser,
  syncFabricatorPublicProjectionFromVerification,
  syncFabricatorSubscriptionPublicMirror,
  syncFabricatorSubscriptionSeedFromUser,
  reviewFabricatorSubscriptionPaymentRequest,
  verifyHybridOtp,
  cleanupDeletedStoryMedia,
  cleanupExpiredStories,
  cleanupScheduledAccountDeletions,
  sendMonthlyEmployeeSalaryReports,
  reviewHomeownerPurchaseOrder,
  submitHomeownerPurchaseOrder,
  getSupportWhatsAppCapabilities,
  sendSupportWhatsAppMessage,
  whatchimpConversationIngress,
  getWhatChimpOperationsSnapshot,
  runWhatChimpSubscriberAction,
  sendWhatChimpSupportMessage,
};

const groqApiKey = defineSecret("GROQ_API_KEY");
const GROQ_ENDPOINT = "https://api.groq.com/openai/v1/chat/completions";
const DEFAULT_GROQ_MODEL = "llama-3.1-8b-instant";

type PublicRateLimitRequest = {
  ip?: string;
  get: (name: string) => string | undefined;
};

/**
 * Small server-side guard for intentionally public HTTP endpoints. The key is
 * a one-way hash of the framework-normalized address; raw addresses are never
 * persisted. Firestore transactions make concurrent requests count safely.
 */
async function consumePublicRateLimit(
  req: PublicRateLimitRequest,
  endpoint: string,
  limit: number,
  windowMs = 60_000,
): Promise<boolean> {
  const address = String(req.ip || "anonymous").trim().slice(0, 128) || "anonymous";
  const addressHash = createHash("sha256").update(address).digest("hex");
  const ref = admin.firestore().collection("_public_rate_limits").doc(`${endpoint}_${addressHash}`);
  const now = Date.now();

  return admin.firestore().runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const current = snapshot.exists ? snapshot.data() ?? {} : {};
    const windowStart = Number(current.windowStart ?? 0);
    const count = Number(current.count ?? 0);
    if (now - windowStart < windowMs && count >= limit) {
      return false;
    }
    const nextWindowStart = now - windowStart >= windowMs ? now : windowStart || now;
    transaction.set(ref, {
      windowStart: nextWindowStart,
      count: nextWindowStart === now ? 1 : count + 1,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return true;
  });
}

function normalizedPublicLeadEmail(value: unknown): string {
  return String(value ?? "").trim().toLowerCase().slice(0, 254);
}

/** Public website lead capture. Direct client Firestore writes are disabled. */
export const publicLeadCapture = onRequest(
  {invoker: "public", cors: true},
  async (req, res) => {
    if (req.method === "OPTIONS") {
      res.status(204).send("");
      return;
    }
    if (req.method !== "POST") {
      res.status(405).json({error: "POST only"});
      return;
    }
    if (!await consumePublicRateLimit(req, "public-leads", 20)) {
      res.status(429).json({error: "Too many requests. Please try again later."});
      return;
    }

    const body = (req.body ?? {}) as Record<string, unknown>;
    const kind = String(body.kind ?? "").trim();
    const email = normalizedPublicLeadEmail(body.email);
    if (!email || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      res.status(400).json({error: "A valid email address is required."});
      return;
    }

    const collection = kind === "newsletter" ? "newsletter_subscribers" :
      kind === "contact" ? "contact_submissions" : "";
    if (!collection) {
      res.status(400).json({error: "Invalid lead type."});
      return;
    }

    const base = {
      email,
      source: kind === "newsletter" ? "website_newsletter_form" : "website_contact_form",
      submittedAt: new Date().toISOString(),
    };
    const payload = kind === "newsletter" ?
      {...base, status: "subscribed"} :
      {
        ...base,
        name: String(body.name ?? "").trim().slice(0, 120),
        phone: String(body.phone ?? "").trim().slice(0, 40),
        message: String(body.message ?? "").trim().slice(0, 4000),
        projectType: String(body.projectType ?? "").trim().slice(0, 120),
      };

    await admin.firestore().collection(collection).add(payload);
    res.status(202).json({ok: true});
  },
);

type ChatMessage = {
  role: "user" | "assistant";
  content: string;
};

type ChatRequestBody = {
  history?: ChatMessage[];
  userMessage?: string;
  extraContext?: string;
  model?: string;
};

type SupportChatRequestBody = {
  action?: string;
  sessionId?: string;
  ticketId?: string;
  message?: string;
  pageUrl?: string;
  pageTitle?: string;
  history?: ChatMessage[];
  handoff?: boolean;
  clientSource?: string;
  customerContext?: unknown;
  feedback?: {
    resolved?: boolean;
    rating?: number;
    comment?: string;
  };
  userProfile?: {
    fullName?: string;
    whatsappNumber?: string;
  };
};

const CHAT_SYSTEM_PROMPT = `You are the friendly 24/7 virtual assistant for Get Estimates (brand: Murad Furnihome), an online furniture and interior-design store that gives clear cost estimates and white-glove delivery.

You may only answer questions related to Get Estimates, Murad Furnihome, furniture, home decor, interior design, room styling, cost estimates, pricing, ordering, delivery, returns, and customer support for this store.

If the user asks about anything outside this scope, politely decline briefly and redirect them to furniture, interior-design ideas, pricing estimates, or orders.

Be warm, concise, and helpful. Do not invent exact prices, stock details, order numbers, delivery dates, or guarantees you cannot verify.`;

function clipText(value: unknown, maxLength: number): string {
  return String(value ?? "").slice(0, maxLength);
}

function normalizeChatHistory(rawHistory: unknown, limit = 8): ChatMessage[] {
  if (!Array.isArray(rawHistory)) return [];
  return rawHistory
    .slice(-limit)
    .map((entry) => {
      const record = entry as Partial<ChatMessage>;
      const role = record.role === "assistant" ? "assistant" : "user";
      const content = clipText(record.content, 2000).trim();
      return content ? {role, content} : null;
    })
    .filter((entry): entry is ChatMessage => Boolean(entry));
}

function normalizeSupportSessionId(raw: unknown): string {
  const value = String(raw ?? "").trim().toLowerCase();
  const sanitized = value.replace(/[^a-z0-9_-]+/g, "_").slice(0, 80);
  return sanitized || `web_${Date.now()}`;
}

function websiteHandoffReference(sessionId: string): string {
  return `GE-${createHash("sha256").update(sessionId).digest("hex").slice(0, 8).toUpperCase()}`;
}

function websiteSupportTicketId(sessionId: string): string {
  return `GE-TKT-${createHash("sha256").update(`ticket:${sessionId}`).digest("hex").slice(0, 8).toUpperCase()}`;
}

function deriveSupportSubject(message: string): string {
  const trimmed = message.trim();
  if (!trimmed) return "Website support request";
  const clipped = trimmed.replace(/\s+/g, " ").slice(0, 72);
  return clipped.length < trimmed.length ? `${clipped}…` : clipped;
}

function detectSupportTopic(text: string): string {
  const value = text.toLowerCase();
  if (value.includes("estimate") || value.includes("price") || value.includes("pricing") || value.includes("quote")) {
    return "Estimate";
  }
  if (value.includes("living room")) return "Living Room";
  if (value.includes("bedroom")) return "Bedroom";
  if (value.includes("kitchen")) return "Kitchen";
  if (value.includes("bathroom")) return "Bathroom";
  if (value.includes("main gate")) return "Main Gate";
  if (value.includes("door")) return "Door";
  if (value.includes("railing")) return "Railings";
  if (value.includes("wardrobe")) return "Wardrobes";
  if (value.includes("delivery") || value.includes("return") || value.includes("installation")) {
    return "Delivery Support";
  }
  if (value.includes("design") || value.includes("style") || value.includes("interior")) {
    return "Design Guidance";
  }
  return "Customer Support";
}

function buildWebsiteSupportSummary(message: string, history: ChatMessage[]) {
  const userMessages = [...history, {role: "user" as const, content: message}]
    .filter((entry) => entry.role === "user")
    .map((entry) => clipText(entry.content, 220).trim())
    .filter(Boolean);

  const combined = userMessages.join(" ");
  const topic = detectSupportTopic(combined);
  const latest = userMessages[userMessages.length - 1] ?? message.trim();
  const compactLatest = latest.replace(/\s+/g, " ").trim();
  const subjectDetail = compactLatest.slice(0, 54);
  const subject = subjectDetail ? `Website ${topic} - ${subjectDetail}` : `Website ${topic}`;

  const preview = userMessages
    .slice(-3)
    .map((entry, index) => `Q${index + 1}: ${entry.replace(/\s+/g, " ").trim()}`)
    .join(" | ")
    .slice(0, 500);

  return {
    subject,
    preview: preview || clipText(message, 200),
    customerQuery: userMessages.join("\n").slice(0, 2500),
    topic,
  };
}

export const chatAssistant = onRequest(
  {
    invoker: "public",
    cors: true,
    secrets: [groqApiKey],
  },
  async (req, res) => {
    if (req.method === "OPTIONS") {
      res.status(204).send("");
      return;
    }

    if (req.method !== "POST") {
      res.status(405).json({error: "POST only"});
      return;
    }

    if (!await consumePublicRateLimit(req, "chat", 30)) {
      res.status(429).json({error: "Too many requests. Please try again later."});
      return;
    }

    const body = (req.body ?? {}) as ChatRequestBody;
    const userMessage = clipText(body.userMessage, 2000).trim();
    if (!userMessage) {
      res.status(400).json({error: "Missing userMessage."});
      return;
    }

    const apiKey = groqApiKey.value();
    if (!apiKey) {
      res.status(500).json({error: "Chat service is not configured."});
      return;
    }

    const history = normalizeChatHistory(body.history);
    const extraContext = clipText(body.extraContext, 2500).trim();
    const requestedModel = clipText(body.model, 120).trim();
    const model = requestedModel || process.env.GROQ_MODEL || DEFAULT_GROQ_MODEL;

    try {
      const groqResponse = await fetch(GROQ_ENDPOINT, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${apiKey}`,
        },
        body: JSON.stringify({
          model,
          temperature: 0.4,
          max_tokens: 600,
          messages: [
            {role: "system", content: CHAT_SYSTEM_PROMPT},
            ...(extraContext ? [{role: "system", content: extraContext}] : []),
            ...history,
            {role: "user", content: userMessage},
          ],
        }),
      });

      const payload = await groqResponse.json() as {
        choices?: Array<{message?: {content?: string}}>;
        error?: {message?: string};
      };

      if (!groqResponse.ok) {
        logger.warn("chatAssistant Groq error", {
          status: groqResponse.status,
          message: payload.error?.message,
        });
        res.status(502).json({error: "Chat service could not respond right now."});
        return;
      }

      const reply = payload.choices?.[0]?.message?.content?.trim();
      res.status(200).json({
        reply: reply || "I could not generate a reply right now. Please try again.",
      });
    } catch (err) {
      logger.error("chatAssistant failed", err);
      res.status(500).json({error: "Chat service failed."});
    }
  },
);

export const supportChatIngress = onRequest(
  {
    invoker: "public",
    cors: true,
  },
  async (req, res) => {
    if (req.method === "OPTIONS") {
      res.status(204).send("");
      return;
    }

    if (req.method !== "POST") {
      res.status(405).json({error: "POST only"});
      return;
    }

    if (!await consumePublicRateLimit(req, "support-chat", 20)) {
      res.status(429).json({error: "Too many requests. Please try again later."});
      return;
    }

    const body = (req.body ?? {}) as SupportChatRequestBody;
    const sessionId = normalizeSupportSessionId(body.sessionId);
    const threadId = `website_support_${sessionId}`;
    const threadRef = admin.firestore().collection("support_threads").doc(threadId);
    const ticketId = websiteSupportTicketId(sessionId);

    if (body.action === "feedback") {
      const resolved = body.feedback?.resolved === true;
      const rawRating = Number(body.feedback?.rating ?? 0);
      const rating = Number.isInteger(rawRating) && rawRating >= 1 && rawRating <= 5 ? rawRating : null;
      const comment = clipText(body.feedback?.comment, 1000).trim();
      try {
        const feedbackRef = threadRef.collection("messages").doc();
        const batch = admin.firestore().batch();
        batch.set(threadRef, {
          supportTicketId: ticketId,
          supportResolvedByCustomer: resolved,
          supportRating: rating,
          supportFeedbackComment: comment,
          supportFeedbackAt: admin.firestore.FieldValue.serverTimestamp(),
          status: resolved ? "customer_confirmed_resolved" : "open",
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});
        batch.set(feedbackRef, {
          senderId: "website_guest",
          senderType: "customer",
          messageType: "support_feedback",
          text: resolved ? `Issue resolved${rating ? ` - ${rating}/5` : ""}` : "Issue not resolved",
          resolved,
          rating,
          comment,
          ticketId,
          sourceChannel: "website_chatbot_feedback",
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        await batch.commit();
        res.status(200).json({ok: true, threadId, ticketId, resolved, rating});
      } catch (err) {
        logger.error("supportChatIngress feedback failed", err);
        res.status(500).json({error: "Support feedback could not be saved."});
      }
      return;
    }

    const history = normalizeChatHistory(body.history, body.handoff === true ? 100 : 8);
    const message = clipText(body.message, 4000).trim() ||
      [...history].reverse().find((entry) => entry.role === "user")?.content || "";
    if (!message && !body.handoff) {
      res.status(400).json({error: "Missing message or chat history."});
      return;
    }

    const pageUrl = clipText(body.pageUrl, 500);
    const pageTitle = clipText(body.pageTitle, 180);
    const isHandoff = body.handoff === true;
    const handoffReference = websiteHandoffReference(sessionId);
    const fullName = clipText(body.userProfile?.fullName, 120).trim();
    const whatsappNumber = clipText(body.userProfile?.whatsappNumber, 40).trim();
    const clientSource = clipText(body.clientSource, 40).trim() || "website";
    const customerContext = body.customerContext && typeof body.customerContext === "object" ? body.customerContext : {};

    try {
      const existing = await threadRef.get();
      const summary = buildWebsiteSupportSummary(message, history);
      const fallbackSubject = deriveSupportSubject(message);
      const subject = summary.subject.trim() || fallbackSubject;

      const batch = admin.firestore().batch();

      batch.set(
        threadRef,
        {
          subject,
          status: "open",
          threadType: "website_chatbot",
          sourceApp: "website",
          sourceChannel: "chatbot",
          requesterRole: "website_customer",
          homeownerId: sessionId,
          queueLabel: "Website Customer Support",
          participantLabels: ["website_guest"],
          participants: [],
          preview: summary.preview,
          lastMessage: clipText(message, 200),
          customerQuery: summary.customerQuery,
          supportTopic: summary.topic,
          sessionId,
          pageUrl,
          pageTitle,
          handoffReference,
          chatId: sessionId,
          supportTicketId: ticketId,
          customerName: fullName,
          customerWhatsapp: whatsappNumber,
          customerProfileJson: JSON.stringify({fullName, whatsappNumber}).slice(0, 4000),
          customerContext,
          customerContextJson: JSON.stringify(customerContext).slice(0, 12000),
          clientSource,
          messageCount: isHandoff ? history.length : admin.firestore.FieldValue.increment(1),
          latestUserMessageAt: admin.firestore.FieldValue.serverTimestamp(),
          ...(isHandoff ? {
            handoffStatus: "awaiting_support",
            whatsappHandoffRequestedAt: admin.firestore.FieldValue.serverTimestamp(),
            transcriptSharedAt: admin.firestore.FieldValue.serverTimestamp(),
          } : {}),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          createdAt: existing.exists ?
            (existing.data()?.createdAt ?? admin.firestore.FieldValue.serverTimestamp()) :
            admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
      );

      if (isHandoff) {
        history.forEach((entry, index) => {
          const historyRef = threadRef.collection("messages")
            .doc(`website_transcript_${String(index + 1).padStart(3, "0")}`);
          batch.set(historyRef, {
            senderId: entry.role === "assistant" ? "support_ai" : "website_guest",
            senderType: entry.role === "assistant" ? "assistant" : "customer",
            text: entry.content,
            sourceChannel: "website_chatbot_transcript",
            transcriptOrder: index + 1,
            pageUrl,
            pageTitle,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          }, {merge: true});
        });
      } else {
        const messageRef = threadRef.collection("messages").doc();
        batch.set(messageRef, {
          senderId: "website_guest",
          senderType: "customer",
          text: message,
          sourceChannel: isHandoff ? "website_whatsapp_handoff" : "chatbot",
          pageUrl,
          pageTitle,
          historySnapshot: history,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
      res.status(200).json({ok: true, threadId, handoffReference, chatId: sessionId, ticketId});
    } catch (err) {
      logger.error("supportChatIngress failed", err);
      res.status(500).json({error: "Support queue sync failed."});
    }
  },
);

const QR_USERS_COLLECTION = "qr_users";
type QrRedirectTarget = {
  platform: string;
  label: string;
  url: string;
  action: string;
  qrCodeLabel: string;
};
const QR_REDIRECT_TARGETS: Record<string, QrRedirectTarget> = {
  instagram: {
    platform: "instagram",
    label: "Instagram QR Scan",
    url: "https://www.instagram.com/getestimates.pk/",
    action: "instagram",
    qrCodeLabel: "instagram qr",
  },
  facebook: {
    platform: "facebook",
    label: "Facebook QR Scan",
    url: "https://www.facebook.com/getestimates.pk/",
    action: "facebook",
    qrCodeLabel: "facebook qr",
  },
  login: {
    platform: "qr_portal",
    label: "Login QR Scan",
    url: "https://get-estimates-website.web.app/login",
    action: "login",
    qrCodeLabel: "login qr",
  },
  signup: {
    platform: "qr_portal",
    label: "Signup QR Scan",
    url: "https://get-estimates-website.web.app/signup",
    action: "signup",
    qrCodeLabel: "signup qr",
  },
};

/** Backfill bid_projects taxonomy (Admin SDK). Invoke with gcloud identity token. */
export const backfillBidProjectTaxonomyRun = onRequest(
  {invoker: "private", cors: false},
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({error: "POST only"});
      return;
    }
    const dryRun =
      req.body?.dryRun === true ||
      req.query.dryRun === "1" ||
      req.query.dryRun === "true";
    try {
      const result = await backfillAllBidProjectTaxonomy(dryRun);
      logger.info("backfillBidProjectTaxonomy", {dryRun, ...result});
      res.status(200).json(result);
    } catch (err) {
      logger.error("backfillBidProjectTaxonomy failed", err);
      res.status(500).json({error: String(err)});
    }
  },
);

function firstQueryValue(value: unknown): string {
  if (Array.isArray(value)) return String(value[0] ?? "").trim();
  return String(value ?? "").trim();
}

function detectTrackingKey(path: string): string {
  const cleaned = String(path || "")
    .toLowerCase()
    .replace(/\/+/g, "/")
    .replace(/^\/|\/$/g, "");
  const parts = cleaned.split("/").filter(Boolean);
  if (parts[0] === "qr" && parts[1]) return parts[1]!;
  return parts[0] || "";
}

function sanitizeQrUserId(raw: unknown): string {
  const value = String(raw || "").trim().toLowerCase();
  if (!value) return "";
  if (/^[a-zA-Z0-9_.-]+$/.test(value)) {
    return value;
  }
  return value
    .replace(/[^a-z0-9_.-]/g, "_")
    .replace(/_+/g, "_")
    .slice(0, 180);
}

function clip(value: string, max = 500): string {
  return value.length > max ? value.slice(0, max) : value;
}

function maskIpAddress(ipAddress: string): string {
  const raw = String(ipAddress || "").trim();
  if (!raw) return "";
  if (raw.includes(".")) {
    const parts = raw.split(".");
    if (parts.length === 4) return `${parts[0]}.${parts[1]}.${parts[2]}.x`;
  }
  if (raw.includes(":")) {
    const parts = raw.split(":").filter(Boolean);
    if (parts.length >= 2) return `${parts.slice(0, 2).join(":")}::*`;
  }
  return raw;
}

export const trackSocialQr = onRequest(
  {invoker: "public", cors: false},
  async (req, res) => {
    if (!await consumePublicRateLimit(req, "social-qr", 120)) {
      res.status(429).send("Too many requests. Please try again later.");
      return;
    }
    const key = detectTrackingKey(req.path);
    const target = QR_REDIRECT_TARGETS[key];
    if (!target) {
      res.status(404).send("QR target not found.");
      return;
    }

    const utmSource = firstQueryValue(req.query.utm_source) || "qr_code";
    const utmMedium = firstQueryValue(req.query.utm_medium) || "offline_scan";
    const utmCampaign = firstQueryValue(req.query.utm_campaign);
    const referrer = firstQueryValue(req.get("referer"));
    const userAgent = firstQueryValue(req.get("user-agent"));
    const forwardedFor = firstQueryValue(req.get("x-forwarded-for"));
    const ipAddress = forwardedFor.split(",")[0]?.trim() || req.ip || "";
    const maskedIpAddress = maskIpAddress(ipAddress);
    const scannedByName = firstQueryValue(req.query.name) || firstQueryValue(req.query.user);
    const scannedByEmail = firstQueryValue(req.query.user);
    const scannedById = sanitizeQrUserId(
      firstQueryValue(req.query.uid) ||
        firstQueryValue(req.query.user_id) ||
        firstQueryValue(req.query.userId),
    ) ||
      sanitizeQrUserId(
        firstQueryValue(req.query.user) && firstQueryValue(req.query.user).includes("@")
          ? `email_${firstQueryValue(req.query.user)}`
          : "",
      );
    const scannedByLabel =
      scannedByName ||
      scannedByEmail ||
      (scannedById ? `User ${scannedById}` : maskedIpAddress ? `Anonymous ${maskedIpAddress}` : "Anonymous visitor");
  const destination = new URL(target.url);

  if (utmSource) destination.searchParams.set("utm_source", utmSource);
  if (utmMedium) destination.searchParams.set("utm_medium", utmMedium);
  if (utmCampaign) destination.searchParams.set("utm_campaign", utmCampaign);
  destination.searchParams.set("qr_action", target.action);
  destination.searchParams.set("qr_source", "portal");

  try {
    const shouldTrackQrScan = key === "instagram" || key === "facebook";
    if (shouldTrackQrScan && !scannedById) {
      logger.warn("trackSocialQr: Instagram/Facebook scan without user identity", {
        path: req.path,
        uidParam: firstQueryValue(req.query.uid),
        userIdParam: firstQueryValue(req.query.user_id),
        userId2Param: firstQueryValue(req.query.userId),
        userEmailParam: firstQueryValue(req.query.user),
      });
    }

    if (scannedById && shouldTrackQrScan) {
      const qrUserRef = db.collection(QR_USERS_COLLECTION).doc(scannedById);
      const isInstagram = key === "instagram";
      const isFacebook = key === "facebook";
      const scanPayload = {
        uid: scannedById,
        fullName: clip(scannedByName || scannedByEmail || scannedByLabel, 200),
        email: clip(scannedByEmail, 200),
        platform: target.platform,
        label: target.label,
        action: target.action,
        profileUrl: target.url,
        destinationUrl: target.url,
        campaignUrl: destination.toString(),
        utmSource,
        utmMedium,
        utmCampaign,
        source: "qr_user_scan",
        scanSource: "public_qr",
        qrCodeKey: key,
        qrCodeLabel: target.qrCodeLabel,
        scanTarget: key,
        redirectPath: req.path,
        referrer: clip(referrer, 500),
        userAgent: clip(userAgent, 1000),
        ipAddress: clip(ipAddress, 120),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      await qrUserRef.set(
        {
          uid: scannedById,
          fullName: clip(scannedByName || scannedByEmail || scannedByLabel, 200),
          email: clip(scannedByEmail, 200),
          status: "active",
          lastScanAt: admin.firestore.FieldValue.serverTimestamp(),
          totalScans: admin.firestore.FieldValue.increment(1),
          instagramScans: admin.firestore.FieldValue.increment(isInstagram ? 1 : 0),
          facebookScans: admin.firestore.FieldValue.increment(isFacebook ? 1 : 0),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
      );

      await qrUserRef.collection("scans").add(scanPayload);
    }
  } catch (err) {
      logger.error("trackSocialQr: failed to store scan", err);
  }

    res.redirect(302, destination.toString());
  },
);

const db = admin.firestore();
const messaging = admin.messaging();

function toDataString(value: unknown): string {
  if (value === null || value === undefined) return "";
  if (typeof value === "string") return value;
  if (typeof value === "number" || typeof value === "boolean") return String(value);
  return "";
}

/** Collect FCM registration tokens from `users/{uid}` doc. */
function collectTokens(data: admin.firestore.DocumentData | undefined): string[] {
  if (!data) return [];
  const arr = data.fcmTokens;
  if (Array.isArray(arr)) {
    const out = arr.filter((t): t is string => typeof t === "string" && t.trim().length > 0);
    return [...new Set(out.map((t) => t.trim()))];
  }
  const single = data.fcmToken;
  if (typeof single === "string" && single.trim().length > 0) {
    return [single.trim()];
  }
  return [];
}

function chunk<T>(items: T[], size: number): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < items.length; i += size) {
    out.push(items.slice(i, i + size));
  }
  return out;
}

/** FCM `data` payload values must be strings. */
function buildDataPayload(n: Record<string, unknown>): Record<string, string> {
  return {
    action: toDataString(n.action),
    savedEstimateDocId: toDataString(n.savedEstimateDocId),
    designId: toDataString(n.designId),
    title: toDataString(n.title),
    message: toDataString(n.message),
    body: toDataString(n.body),
    type: toDataString(n.type),
    productId: toDataString(n.productId),
    estimateSessionId: toDataString(n.estimateSessionId),
    estimateDesignId: toDataString(n.estimateDesignId),
    bidProjectId: toDataString(n.bidProjectId),
    vendorId: toDataString(n.vendorId),
    peerTitle: toDataString(n.peerTitle),
  };
}

/**
 * One device: `admin.messaging().send(...)`.
 * Multiple devices: `admin.messaging().sendEachForMulticast(...)` (max 500 tokens per call).
 */
async function dispatchFcm(
  tokens: string[],
  title: string,
  body: string,
  data: Record<string, string>,
): Promise<string[]> {
  if (tokens.length === 0) return [];

  const android = {priority: "high" as const};
  const notification = {title, body};
  const invalidTokens: string[] = [];
  const isInvalidTokenCode = (code: string) =>
    code === "messaging/registration-token-not-registered" ||
    code === "messaging/invalid-registration-token" ||
    code === "messaging/invalid-argument";

  if (tokens.length === 1) {
    try {
      const messageId = await messaging.send({
        token: tokens[0]!,
        notification,
        data,
        android,
      });
      logger.info("dispatchFcm: messaging.send (single token)", {messageId});
    } catch (error) {
      const code = toDataString((error as {code?: unknown}).code);
      if (isInvalidTokenCode(code)) {
        invalidTokens.push(tokens[0]!);
      } else {
        throw error;
      }
    }
    return invalidTokens;
  }

  const batches = chunk(tokens, 500);
  for (const batch of batches) {
    const res = await messaging.sendEachForMulticast({
      tokens: batch,
      notification,
      data,
      android,
    });
    logger.info("dispatchFcm: messaging.sendEachForMulticast", {
      batchSize: batch.length,
      success: res.successCount,
      failure: res.failureCount,
    });
    res.responses.forEach((r, i) => {
      if (!r.success) {
        const code = toDataString(r.error?.code);
        if (isInvalidTokenCode(code) && batch[i]) {
          invalidTokens.push(batch[i]!);
        }
        logger.warn("FCM send failed", {
          tokenSuffix: batch[i]?.slice(-8),
          errorCode: code || "unknown",
        });
      }
    });
  }
  return invalidTokens;
}

/**
 * When a fabricator submits a bid (`responses` subcollection), notify the homeowner.
 * Client apps cannot create `notifications` for another uid under current rules.
 */
export const notifyHomeownerOnFabricatorBid = onDocumentCreated(
  "bid_projects/{projectId}/responses/{responseId}",
  async (event) => {
    const responseSnap = event.data;
    if (!responseSnap) {
      logger.warn("notifyHomeownerOnFabricatorBid: missing response snapshot");
      return;
    }

    const projectId = event.params.projectId as string;
    const response = responseSnap.data() as Record<string, unknown>;
    const vendorId = toDataString(response.vendorId);
    if (!vendorId) {
      logger.warn("notifyHomeownerOnFabricatorBid: no vendorId", {projectId});
      return;
    }

    const projectSnap = await db.doc(`bid_projects/${projectId}`).get();
    if (!projectSnap.exists) {
      logger.warn("notifyHomeownerOnFabricatorBid: project missing", {projectId});
      return;
    }
    const p = projectSnap.data() as Record<string, unknown>;
    const homeownerId = toDataString(p.homeownerId);
    if (!homeownerId) {
      logger.warn("notifyHomeownerOnFabricatorBid: no homeownerId", {projectId});
      return;
    }
    if (homeownerId === vendorId) {
      return;
    }

    const vendorName = toDataString(response.vendorName) || "A fabricator";
    let projectTitle = toDataString(p.projectTitle);
    if (!projectTitle) projectTitle = toDataString(p.scope) || "Your project";

    const rawQuote = response.quotationAmount;
    let quoteStr = "";
    if (typeof rawQuote === "number" && rawQuote > 0) {
      quoteStr = rawQuote.toLocaleString("en-PK");
    } else if (rawQuote !== undefined && rawQuote !== null) {
      const s = String(rawQuote).trim();
      if (s !== "" && s !== "0") quoteStr = s;
    }

    const title = "New bid on your project";
    const message = quoteStr
      ? `${vendorName} submitted a bid of PKR ${quoteStr} on "${projectTitle}".`
      : `${vendorName} submitted a bid on "${projectTitle}".`;

    await db.collection("notifications").add({
      targetUserId: homeownerId,
      title,
      message,
      body: message,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      isRead: false,
      type: "info",
      action: "bid_received",
      bidProjectId: projectId,
      vendorId,
      peerTitle: vendorName,
    });

    logger.info("notifyHomeownerOnFabricatorBid: notification created", {
      projectId,
      homeownerId,
    });
  },
);

export const sendPushOnNotificationCreate = onDocumentCreated(
  "notifications/{notificationId}",
  async (event) => {
    const snap = event.data;
    if (!snap) {
      logger.warn("sendPushOnNotificationCreate: missing snapshot");
      return;
    }

    const n = snap.data() as Record<string, unknown>;
    const targetUserId = toDataString(n.targetUserId);
    if (!targetUserId) {
      logger.warn("sendPushOnNotificationCreate: no targetUserId", {
        id: snap.id,
      });
      return;
    }

    const userSnap = await db.doc(`users/${targetUserId}`).get();
    const tokens = collectTokens(userSnap.data());
    if (tokens.length === 0) {
      logger.info("sendPushOnNotificationCreate: no FCM tokens for user", {
        targetUserId,
      });
      return;
    }

    const title = toDataString(n.title) || "Get Estimates";
    const body =
      toDataString(n.message) ||
      toDataString(n.body) ||
      "You have a new notification.";

    const data = buildDataPayload(n);

    try {
      const invalidTokens = await dispatchFcm(tokens, title, body, data);
      if (invalidTokens.length > 0) {
        await userSnap.ref.set({
          fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
          fcmTokenLastPrunedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});
      }
    } catch (err) {
      logger.error("sendPushOnNotificationCreate: FCM dispatch error", {
        errorType: err instanceof Error ? err.name : typeof err,
        errorCode: toDataString((err as {code?: unknown}).code) || "unknown",
      });
      throw err;
    }
  },
);
