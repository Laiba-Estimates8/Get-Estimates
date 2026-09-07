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
exports.sendPushOnNotificationCreate = void 0;
const admin = __importStar(require("firebase-admin"));
const firebase_functions_1 = require("firebase-functions");
const firestore_1 = require("firebase-functions/v2/firestore");
const push_delivery_1 = require("./push_delivery");
function toDataString(value) {
    if (value === null || value === undefined)
        return "";
    if (typeof value === "string")
        return value;
    if (typeof value === "number" || typeof value === "boolean")
        return String(value);
    return "";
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
exports.sendPushOnNotificationCreate = (0, firestore_1.onDocumentCreated)("notifications/{notificationId}", async (event) => {
    const db = admin.firestore();
    const messaging = admin.messaging();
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
    const tokens = (0, push_delivery_1.collectPushTokens)(userSnap.data());
    if (tokens.length === 0) {
        await snap.ref.update({ pushDelivery: { status: "no_device", attempted: 0, accepted: 0, failed: 0,
                updatedAt: admin.firestore.FieldValue.serverTimestamp() } });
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
        const result = await (0, push_delivery_1.sendPushToDevices)(messaging, tokens, title, body, data);
        const { invalidTokens, ...counts } = result;
        const status = result.accepted === tokens.length ? "accepted" : result.accepted > 0 ? "partial" : "failed";
        await snap.ref.update({ pushDelivery: { ...counts, status,
                updatedAt: admin.firestore.FieldValue.serverTimestamp() } });
        firebase_functions_1.logger.info("Notification push result", { notificationId: snap.id, targetUserId, ...counts, status });
        if (invalidTokens.length > 0) {
            // Check the current legacy value so a concurrent token refresh is preserved.
            await db.runTransaction(async (transaction) => {
                const current = await transaction.get(userSnap.ref);
                if (!current.exists)
                    return;
                transaction.update(userSnap.ref, {
                    fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
                    ...(invalidTokens.includes(current.data()?.fcmToken) ?
                        { fcmToken: admin.firestore.FieldValue.delete() } : {}),
                    fcmTokenLastPrunedAt: admin.firestore.FieldValue.serverTimestamp(),
                });
            });
        }
    }
    catch (err) {
        firebase_functions_1.logger.error("sendPushOnNotificationCreate: FCM dispatch error", {
            errorType: err instanceof Error ? err.name : typeof err,
            errorCode: toDataString(err.code) || "unknown",
        });
        throw err;
    }
});
//# sourceMappingURL=notification_push.js.map