import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {collectPushTokens, sendPushToDevices} from "./push_delivery";
function toDataString(value: unknown): string {
  if (value === null || value === undefined) return "";
  if (typeof value === "string") return value;
  if (typeof value === "number" || typeof value === "boolean") return String(value);
  return "";
}
/** FCM `data` payload values must be strings. */
export function buildDataPayload(n: Record<string, unknown>): Record<string, string> {
  return {
    notificationId: toDataString(n.notificationId),
    route: toDataString(n.route),
    deepLink: toDataString(n.deepLink),
    storyId: toDataString(n.storyId),
    ownerId: toDataString(n.ownerId),
    inquiryId: toDataString(n.inquiryId),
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

export const sendPushOnNotificationCreate = onDocumentCreated(
  "notifications/{notificationId}",
  async (event) => {
    const db = admin.firestore();
    const messaging = admin.messaging();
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
    const tokens = collectPushTokens(userSnap.data());
    if (tokens.length === 0) {
      await snap.ref.update({pushDelivery: {status: "no_device", attempted: 0, accepted: 0, failed: 0,
        updatedAt: admin.firestore.FieldValue.serverTimestamp()}});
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

    const data = buildDataPayload({...n, notificationId: snap.id});

    try {
      const result = await sendPushToDevices(messaging, tokens, title, body, data);
      const {invalidTokens, ...counts} = result;
      const status = result.accepted === tokens.length ? "accepted" : result.accepted > 0 ? "partial" : "failed";
      await snap.ref.update({pushDelivery: {...counts, status,
        updatedAt: admin.firestore.FieldValue.serverTimestamp()}});
      logger.info("Notification push result", {notificationId: snap.id, targetUserId, ...counts, status});
      if (invalidTokens.length > 0) {
        // Check the current legacy value so a concurrent token refresh is preserved.
        await db.runTransaction(async (transaction) => {
          const current = await transaction.get(userSnap.ref);
          if (!current.exists) return;
          transaction.update(userSnap.ref, {
            fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
            ...(invalidTokens.includes(current.data()?.fcmToken) ?
              {fcmToken: admin.firestore.FieldValue.delete()} : {}),
            fcmTokenLastPrunedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        });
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
