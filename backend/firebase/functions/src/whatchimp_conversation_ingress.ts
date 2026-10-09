import * as admin from "firebase-admin";
import {createHmac, timingSafeEqual} from "node:crypto";
import {logger} from "firebase-functions";
import {defineSecret} from "firebase-functions/params";
import {onRequest} from "firebase-functions/v2/https";
import {processBotAction} from "./whatchimp_bot_service";

const WHATCHIMP_WEBHOOK_SECRET = defineSecret("WHATCHIMP_WEBHOOK_SECRET");

const MAX_CLOCK_SKEW_MS = 5 * 60 * 1000;
const MAX_BODY_BYTES = 256 * 1024;

function text(value: unknown, maxLength = 4000): string {
  return typeof value === "string" ? value.trim().slice(0, maxLength) : "";
}

function safeId(value: unknown, fallback: string): string {
  const normalized = text(value, 180).replace(/[^a-zA-Z0-9_-]/g, "");
  return normalized || fallback;
}

function secureEqual(left: string, right: string): boolean {
  const leftBuffer = Buffer.from(left, "utf8");
  const rightBuffer = Buffer.from(right, "utf8");
  return leftBuffer.length === rightBuffer.length &&
    timingSafeEqual(leftBuffer, rightBuffer);
}

function verifiedRequest(
  timestamp: string,
  signature: string,
  rawBody: string,
): boolean {
  const timestampMs = Number(timestamp);
  if (!Number.isFinite(timestampMs) ||
      Math.abs(Date.now() - timestampMs) > MAX_CLOCK_SKEW_MS) {
    return false;
  }
  const secret = WHATCHIMP_WEBHOOK_SECRET.value();
  if (!secret) return false;
  const expected = createHmac("sha256", secret)
    .update(`${timestamp}.${rawBody}`)
    .digest("hex");
  return secureEqual(signature.replace(/^sha256=/, ""), expected);
}

export const whatchimpConversationIngress = onRequest(
  {secrets: [WHATCHIMP_WEBHOOK_SECRET]},
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({error: "POST only"});
      return;
    }

    const rawBody = req.rawBody?.toString("utf8") ?? "";
    if (!rawBody || Buffer.byteLength(rawBody, "utf8") > MAX_BODY_BYTES) {
      res.status(413).json({error: "Invalid request body"});
      return;
    }
    const timestamp = text(req.get("x-get-estimates-timestamp"), 30);
    const signature = text(req.get("x-get-estimates-signature"), 160);
    if (!verifiedRequest(timestamp, signature, rawBody)) {
      res.status(401).json({error: "Invalid sync signature"});
      return;
    }

    const body = (req.body ?? {}) as Record<string, unknown>;
    if (typeof body.action === "string" && body.action.startsWith("bot_")) {
      try {
        const result = await processBotAction(body);
        res.status(result.busy ? 409 : result.ok ? 200 : 400).json(result);
      } catch {
        logger.error("WhatChimp bot action failed", {action: body.action});
        res.status(503).json({ok: false, error: "bot_state_unavailable"});
      }
      return;
    }
    const contactKey = text(body.contactKey, 64).toLowerCase();
    if (!/^[a-f0-9]{64}$/.test(contactKey)) {
      res.status(400).json({error: "Invalid contact key"});
      return;
    }
    const inboundText = text(body.inboundText);
    const outboundText = text(body.outboundText);
    if (!inboundText && !outboundText) {
      res.status(400).json({error: "No conversation content"});
      return;
    }

    const eventId = safeId(body.eventId, contactKey.slice(0, 24));
    const threadId = `whatchimp_${contactKey.slice(0, 40)}`;
    const firestore = admin.firestore();
    const threadRef = firestore.collection("support_threads").doc(threadId);
    const operationRef = firestore.collection("support_message_operations")
      .doc(`whatchimp_${eventId}`);
    const now = admin.firestore.Timestamp.now();
    const serviceWindowExpiry = admin.firestore.Timestamp.fromMillis(
      now.toMillis() + 24 * 60 * 60 * 1000,
    );
    const handoff = body.handoff === true;
    const deliveryStatus = text(body.deliveryStatus, 60) || "unknown";
    const chatId = text(body.chatId, 120);
    const ticketId = text(body.ticketId, 120);
    const phoneE164 = text(body.phoneNumber, 20).replace(/\D/g, "");

    try {
      const idempotentReplay = await firestore.runTransaction(
        async (transaction) => {
          const [operationSnap, threadSnap] = await Promise.all([
            transaction.get(operationRef),
            transaction.get(threadRef),
          ]);
          if (operationSnap.exists) return true;

          transaction.set(threadRef, {
            subject: "WhatsApp Conversation",
            status: "open",
            threadType: "whatsapp_support",
            sourceApp: "whatsapp",
            sourceChannel: "whatchimp",
            requesterRole: "whatsapp_customer",
            customerName: "WhatsApp Customer",
            providerContactKey: contactKey,
            chatId,
            supportTicketId: ticketId || threadSnap.data()?.supportTicketId || "",
            lastMessage: inboundText || outboundText,
            unreadCount: inboundText ?
              admin.firestore.FieldValue.increment(1) :
              (threadSnap.data()?.unreadCount ?? 0),
            ...(inboundText ? {
              lastCustomerMessageAt: now,
              sessionExpiresAt: serviceWindowExpiry,
            } : {}),
            handlingMode: handoff ? "human" : threadSnap.data()?.handlingMode || "ai",
            botReplyEnabled: handoff ? false : threadSnap.data()?.botReplyEnabled ?? true,
            aiReplyEnabled: handoff ? false : threadSnap.data()?.aiReplyEnabled ?? true,
            lastDeliveryStatus: deliveryStatus,
            updatedAt: now,
            createdAt: threadSnap.data()?.createdAt ?? now,
          }, {merge: true});

          if (inboundText) {
            transaction.set(
              threadRef.collection("messages").doc(`in_${eventId}`),
              {
                senderId: "whatchimp_customer",
                senderType: "customer",
                text: inboundText,
                sourceChannel: "whatchimp",
                providerMessageId: text(body.providerMessageId, 180),
                createdAt: now,
              },
              {merge: true},
            );
          }
          if (outboundText) {
            transaction.set(
              threadRef.collection("messages").doc(`bot_${eventId}`),
              {
                senderId: "support_ai",
                senderType: "assistant",
                text: outboundText,
                sourceChannel: "whatchimp",
                deliveryStatus,
                transport: "whatchimp",
                createdAt: now,
              },
              {merge: true},
            );
          }
          transaction.set(operationRef, {
            operationId: eventId,
            threadId,
            transport: "whatchimp_sync",
            deliveryStatus,
            createdAt: now,
          });
          if (/^\d{10,15}$/.test(phoneE164)) {
            transaction.set(
              firestore.collection("support_provider_destinations").doc(threadId),
              {phoneE164, provider: "whatchimp", updatedAt: now},
              {merge: true},
            );
          }
          return false;
        },
      );
      res.status(200).json({ok: true, threadId, idempotentReplay});
    } catch (error) {
      logger.error("WhatChimp conversation sync failed", {error, eventId});
      res.status(500).json({error: "Conversation sync failed"});
    }
  },
);
