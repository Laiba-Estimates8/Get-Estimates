/**
 * Sends FCM push when a document is created in `notifications/{id}`.
 * Expects `users/{targetUserId}` to store device tokens in `fcmTokens` (array of strings)
 * or legacy `fcmToken` (single string) — matches homeowner app NotificationService.
 */
import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {onRequest} from "firebase-functions/v2/https";

admin.initializeApp();

import {enrichBidProjectTaxonomyOnWrite, backfillAllBidProjectTaxonomy} from "./bid_project_taxonomy_enrich";
import {onThumbnailCreated} from "./thumbnail_url_stamp";

export {enrichBidProjectTaxonomyOnWrite, onThumbnailCreated};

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
): Promise<void> {
  if (tokens.length === 0) return;

  const android = {priority: "high" as const};
  const notification = {title, body};

  if (tokens.length === 1) {
    const messageId = await messaging.send({
      token: tokens[0]!,
      notification,
      data,
      android,
    });
    logger.info("dispatchFcm: messaging.send (single token)", {messageId});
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
    logger.info("dispatchFcm: messaging.sendEachForMulticast", {
      batchSize: batch.length,
      success: res.successCount,
      failure: res.failureCount,
    });
    res.responses.forEach((r, i) => {
      if (!r.success) {
        logger.warn("FCM send failed", {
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
      await dispatchFcm(tokens, title, body, data);
    } catch (err) {
      logger.error("sendPushOnNotificationCreate: FCM dispatch error", err);
      throw err;
    }
  },
);
