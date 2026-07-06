"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.sendPushOnNotificationCreate = exports.notifyHomeownerOnFabricatorBid = exports.trackSocialQr = exports.backfillBidProjectTaxonomyRun = exports.chatAssistant = exports.onThumbnailCreated = exports.enrichBidProjectTaxonomyOnWrite = void 0;
/**
 * Sends FCM push when a document is created in `notifications/{id}`.
 * Expects `users/{targetUserId}` to store device tokens in `fcmTokens` (array of strings)
 * or legacy `fcmToken` (single string) — matches homeowner app NotificationService.
 */
const admin = __importStar(require("firebase-admin"));
const firebase_functions_1 = require("firebase-functions");
const params_1 = require("firebase-functions/params");
const firestore_1 = require("firebase-functions/v2/firestore");
const https_1 = require("firebase-functions/v2/https");
admin.initializeApp();
const bid_project_taxonomy_enrich_1 = require("./bid_project_taxonomy_enrich");
Object.defineProperty(exports, "enrichBidProjectTaxonomyOnWrite", { enumerable: true, get: function () { return bid_project_taxonomy_enrich_1.enrichBidProjectTaxonomyOnWrite; } });
const thumbnail_url_stamp_1 = require("./thumbnail_url_stamp");
Object.defineProperty(exports, "onThumbnailCreated", { enumerable: true, get: function () { return thumbnail_url_stamp_1.onThumbnailCreated; } });
const groqApiKey = (0, params_1.defineSecret)("GROQ_API_KEY");
const GROQ_ENDPOINT = "https://api.groq.com/openai/v1/chat/completions";
const DEFAULT_GROQ_MODEL = "llama-3.1-8b-instant";
const CHAT_SYSTEM_PROMPT = `You are the friendly 24/7 virtual assistant for Get Estimates (brand: Murad Furnihome), an online furniture and interior-design store that gives clear cost estimates and white-glove delivery.

You may only answer questions related to Get Estimates, Murad Furnihome, furniture, home decor, interior design, room styling, cost estimates, pricing, ordering, delivery, returns, and customer support for this store.

If the user asks about anything outside this scope, politely decline briefly and redirect them to furniture, interior-design ideas, pricing estimates, or orders.

Be warm, concise, and helpful. Do not invent exact prices, stock details, order numbers, delivery dates, or guarantees you cannot verify.`;
function clipText(value, maxLength) {
    return String(value ?? "").slice(0, maxLength);
}
function normalizeChatHistory(rawHistory) {
    if (!Array.isArray(rawHistory))
        return [];
    return rawHistory
        .slice(-8)
        .map((entry) => {
        const record = entry;
        const role = record.role === "assistant" ? "assistant" : "user";
        const content = clipText(record.content, 2000).trim();
        return content ? { role, content } : null;
    })
        .filter((entry) => Boolean(entry));
}
exports.chatAssistant = (0, https_1.onRequest)({
    invoker: "public",
    cors: true,
    secrets: [groqApiKey],
}, async (req, res) => {
    if (req.method === "OPTIONS") {
        res.status(204).send("");
        return;
    }
    if (req.method !== "POST") {
        res.status(405).json({ error: "POST only" });
        return;
    }
    const body = (req.body ?? {});
    const userMessage = clipText(body.userMessage, 2000).trim();
    if (!userMessage) {
        res.status(400).json({ error: "Missing userMessage." });
        return;
    }
    const apiKey = groqApiKey.value();
    if (!apiKey) {
        res.status(500).json({ error: "Chat service is not configured." });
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
                    { role: "system", content: CHAT_SYSTEM_PROMPT },
                    ...(extraContext ? [{ role: "system", content: extraContext }] : []),
                    ...history,
                    { role: "user", content: userMessage },
                ],
            }),
        });
        const payload = await groqResponse.json();
        if (!groqResponse.ok) {
            firebase_functions_1.logger.warn("chatAssistant Groq error", {
                status: groqResponse.status,
                message: payload.error?.message,
            });
            res.status(502).json({ error: "Chat service could not respond right now." });
            return;
        }
        const reply = payload.choices?.[0]?.message?.content?.trim();
        res.status(200).json({
            reply: reply || "I could not generate a reply right now. Please try again.",
        });
    }
    catch (err) {
        firebase_functions_1.logger.error("chatAssistant failed", err);
        res.status(500).json({ error: "Chat service failed." });
    }
});
const QR_USERS_COLLECTION = "qr_users";
const QR_REDIRECT_TARGETS = {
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
exports.backfillBidProjectTaxonomyRun = (0, https_1.onRequest)({ invoker: "private", cors: false }, async (req, res) => {
    if (req.method !== "POST") {
        res.status(405).json({ error: "POST only" });
        return;
    }
    const dryRun = req.body?.dryRun === true ||
        req.query.dryRun === "1" ||
        req.query.dryRun === "true";
    try {
        const result = await (0, bid_project_taxonomy_enrich_1.backfillAllBidProjectTaxonomy)(dryRun);
        firebase_functions_1.logger.info("backfillBidProjectTaxonomy", { dryRun, ...result });
        res.status(200).json(result);
    }
    catch (err) {
        firebase_functions_1.logger.error("backfillBidProjectTaxonomy failed", err);
        res.status(500).json({ error: String(err) });
    }
});
function firstQueryValue(value) {
    if (Array.isArray(value))
        return String(value[0] ?? "").trim();
    return String(value ?? "").trim();
}
function detectTrackingKey(path) {
    const cleaned = String(path || "")
        .toLowerCase()
        .replace(/\/+/g, "/")
        .replace(/^\/|\/$/g, "");
    const parts = cleaned.split("/").filter(Boolean);
    if (parts[0] === "qr" && parts[1])
        return parts[1];
    return parts[0] || "";
}
function sanitizeQrUserId(raw) {
    const value = String(raw || "").trim().toLowerCase();
    if (!value)
        return "";
    if (/^[a-zA-Z0-9_.-]+$/.test(value)) {
        return value;
    }
    return value
        .replace(/[^a-z0-9_.-]/g, "_")
        .replace(/_+/g, "_")
        .slice(0, 180);
}
function clip(value, max = 500) {
    return value.length > max ? value.slice(0, max) : value;
}
function maskIpAddress(ipAddress) {
    const raw = String(ipAddress || "").trim();
    if (!raw)
        return "";
    if (raw.includes(".")) {
        const parts = raw.split(".");
        if (parts.length === 4)
            return `${parts[0]}.${parts[1]}.${parts[2]}.x`;
    }
    if (raw.includes(":")) {
        const parts = raw.split(":").filter(Boolean);
        if (parts.length >= 2)
            return `${parts.slice(0, 2).join(":")}::*`;
    }
    return raw;
}
exports.trackSocialQr = (0, https_1.onRequest)({ invoker: "public", cors: false }, async (req, res) => {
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
    const scannedById = sanitizeQrUserId(firstQueryValue(req.query.uid) ||
        firstQueryValue(req.query.user_id) ||
        firstQueryValue(req.query.userId)) ||
        sanitizeQrUserId(firstQueryValue(req.query.user) && firstQueryValue(req.query.user).includes("@")
            ? `email_${firstQueryValue(req.query.user)}`
            : "");
    const scannedByLabel = scannedByName ||
        scannedByEmail ||
        (scannedById ? `User ${scannedById}` : maskedIpAddress ? `Anonymous ${maskedIpAddress}` : "Anonymous visitor");
    const destination = new URL(target.url);
    if (utmSource)
        destination.searchParams.set("utm_source", utmSource);
    if (utmMedium)
        destination.searchParams.set("utm_medium", utmMedium);
    if (utmCampaign)
        destination.searchParams.set("utm_campaign", utmCampaign);
    destination.searchParams.set("qr_action", target.action);
    destination.searchParams.set("qr_source", "portal");
    try {
        const shouldTrackQrScan = key === "instagram" || key === "facebook";
        if (shouldTrackQrScan && !scannedById) {
            firebase_functions_1.logger.warn("trackSocialQr: Instagram/Facebook scan without user identity", {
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
            await qrUserRef.set({
                uid: scannedById,
                fullName: clip(scannedByName || scannedByEmail || scannedByLabel, 200),
                email: clip(scannedByEmail, 200),
                status: "active",
                lastScanAt: admin.firestore.FieldValue.serverTimestamp(),
                totalScans: admin.firestore.FieldValue.increment(1),
                instagramScans: admin.firestore.FieldValue.increment(isInstagram ? 1 : 0),
                facebookScans: admin.firestore.FieldValue.increment(isFacebook ? 1 : 0),
                updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            }, { merge: true });
            await qrUserRef.collection("scans").add(scanPayload);
        }
    }
    catch (err) {
        firebase_functions_1.logger.error("trackSocialQr: failed to store scan", err);
    }
    res.redirect(302, destination.toString());
});
const db = admin.firestore();
const messaging = admin.messaging();
function toDataString(value) {
    if (value === null || value === undefined)
        return "";
    if (typeof value === "string")
        return value;
    if (typeof value === "number" || typeof value === "boolean")
        return String(value);
    return "";
}
/** Collect FCM registration tokens from `users/{uid}` doc. */
function collectTokens(data) {
    if (!data)
        return [];
    const arr = data.fcmTokens;
    if (Array.isArray(arr)) {
        const out = arr.filter((t) => typeof t === "string" && t.trim().length > 0);
        return [...new Set(out.map((t) => t.trim()))];
    }
    const single = data.fcmToken;
    if (typeof single === "string" && single.trim().length > 0) {
        return [single.trim()];
    }
    return [];
}
function chunk(items, size) {
    const out = [];
    for (let i = 0; i < items.length; i += size) {
        out.push(items.slice(i, i + size));
    }
    return out;
}
/** FCM `data` payload values must be strings. */
function buildDataPayload(n) {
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
async function dispatchFcm(tokens, title, body, data) {
    if (tokens.length === 0)
        return;
    const android = { priority: "high" };
    const notification = { title, body };
    if (tokens.length === 1) {
        const messageId = await messaging.send({
            token: tokens[0],
            notification,
            data,
            android,
        });
        firebase_functions_1.logger.info("dispatchFcm: messaging.send (single token)", { messageId });
        return;
    }
    const batches = chunk(tokens, 500);
    for (const batch of batches) {
        const res = await messaging.sendEachForMulticast({
            tokens: batch,
            notification,
            data,
            android,
        });
        firebase_functions_1.logger.info("dispatchFcm: messaging.sendEachForMulticast", {
            batchSize: batch.length,
            success: res.successCount,
            failure: res.failureCount,
        });
        res.responses.forEach((r, i) => {
            if (!r.success) {
                firebase_functions_1.logger.warn("FCM send failed", {
                    tokenSuffix: batch[i]?.slice(-8),
                    error: r.error?.message,
                });
            }
        });
    }
}
/**
 * When a fabricator submits a bid (`responses` subcollection), notify the homeowner.
 * Client apps cannot create `notifications` for another uid under current rules.
 */
exports.notifyHomeownerOnFabricatorBid = (0, firestore_1.onDocumentCreated)("bid_projects/{projectId}/responses/{responseId}", async (event) => {
    const responseSnap = event.data;
    if (!responseSnap) {
        firebase_functions_1.logger.warn("notifyHomeownerOnFabricatorBid: missing response snapshot");
        return;
    }
    const projectId = event.params.projectId;
    const response = responseSnap.data();
    const vendorId = toDataString(response.vendorId);
    if (!vendorId) {
        firebase_functions_1.logger.warn("notifyHomeownerOnFabricatorBid: no vendorId", { projectId });
        return;
    }
    const projectSnap = await db.doc(`bid_projects/${projectId}`).get();
    if (!projectSnap.exists) {
        firebase_functions_1.logger.warn("notifyHomeownerOnFabricatorBid: project missing", { projectId });
        return;
    }
    const p = projectSnap.data();
    const homeownerId = toDataString(p.homeownerId);
    if (!homeownerId) {
        firebase_functions_1.logger.warn("notifyHomeownerOnFabricatorBid: no homeownerId", { projectId });
        return;
    }
    if (homeownerId === vendorId) {
        return;
    }
    const vendorName = toDataString(response.vendorName) || "A fabricator";
    let projectTitle = toDataString(p.projectTitle);
    if (!projectTitle)
        projectTitle = toDataString(p.scope) || "Your project";
    const rawQuote = response.quotationAmount;
    let quoteStr = "";
    if (typeof rawQuote === "number" && rawQuote > 0) {
        quoteStr = rawQuote.toLocaleString("en-PK");
    }
    else if (rawQuote !== undefined && rawQuote !== null) {
        const s = String(rawQuote).trim();
        if (s !== "" && s !== "0")
            quoteStr = s;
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
    firebase_functions_1.logger.info("notifyHomeownerOnFabricatorBid: notification created", {
        projectId,
        homeownerId,
    });
});
exports.sendPushOnNotificationCreate = (0, firestore_1.onDocumentCreated)("notifications/{notificationId}", async (event) => {
    const snap = event.data;
    if (!snap) {
        firebase_functions_1.logger.warn("sendPushOnNotificationCreate: missing snapshot");
        return;
    }
    const n = snap.data();
    const targetUserId = toDataString(n.targetUserId);
    if (!targetUserId) {
        firebase_functions_1.logger.warn("sendPushOnNotificationCreate: no targetUserId", {
            id: snap.id,
        });
        return;
    }
    const userSnap = await db.doc(`users/${targetUserId}`).get();
    const tokens = collectTokens(userSnap.data());
    if (tokens.length === 0) {
        firebase_functions_1.logger.info("sendPushOnNotificationCreate: no FCM tokens for user", {
            targetUserId,
        });
        return;
    }
    const title = toDataString(n.title) || "Get Estimates";
    const body = toDataString(n.message) ||
        toDataString(n.body) ||
        "You have a new notification.";
    const data = buildDataPayload(n);
    try {
        await dispatchFcm(tokens, title, body, data);
    }
    catch (err) {
        firebase_functions_1.logger.error("sendPushOnNotificationCreate: FCM dispatch error", err);
        throw err;
    }
});
//# sourceMappingURL=index.js.map