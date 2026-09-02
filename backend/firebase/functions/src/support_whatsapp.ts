import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {defineSecret} from "firebase-functions/params";
import {HttpsError, onCall} from "firebase-functions/v2/https";

const WHATSAPP_ACCESS_TOKEN = defineSecret("WHATSAPP_ACCESS_TOKEN");
const WHATSAPP_PHONE_NUMBER_ID = defineSecret("WHATSAPP_PHONE_NUMBER_ID");

const db = admin.firestore();
const supportRoles = new Set([
  "superadmin",
  "super_admin",
  "cto",
  "operationsmanager",
  "admin",
  "support",
  "cx",
]);

function text(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function roleKey(value: unknown): string {
  return text(value).toLowerCase().replace(/[\s-]+/g, "");
}

function isSupportUser(data: Record<string, unknown>): boolean {
  const roles = [data.role, ...(Array.isArray(data.roles) ? data.roles : [])]
    .map(roleKey)
    .filter(Boolean);
  return roles.some((role) => supportRoles.has(role));
}

async function requireSupportUser(uid: string | undefined): Promise<void> {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in again to continue.");
  }
  const userSnap = await db.collection("users").doc(uid).get();
  if (!userSnap.exists || !isSupportUser((userSnap.data() ?? {}) as Record<string, unknown>)) {
    throw new HttpsError("permission-denied", "A Support Desk account is required.");
  }
}

function safeOperationId(value: unknown): string {
  const normalized = text(value).replace(/[^a-zA-Z0-9_-]/g, "");
  if (normalized.length < 12 || normalized.length > 96) {
    throw new HttpsError("invalid-argument", "A valid client operation id is required.");
  }
  return normalized;
}

function normalizedPhone(data: Record<string, unknown>): string | null {
  const candidate = text(
    data.phoneE164 ??
      data.customerPhone ??
      data.customerWhatsapp ??
      data.whatsappNumber ??
      data.phone,
  );
  const digits = candidate.replace(/\D/g, "");
  if (digits.length < 10 || digits.length > 15) {
    return null;
  }
  return digits;
}

async function resolveDestination(
  threadId: string,
  thread: Record<string, unknown>,
): Promise<string> {
  const threadPhone = normalizedPhone(thread);
  if (threadPhone) return threadPhone;

  const destinationSnap = await db.collection("support_provider_destinations")
    .doc(threadId).get();
  const privatePhone = normalizedPhone(
    (destinationSnap.data() ?? {}) as Record<string, unknown>,
  );
  if (!privatePhone) {
    throw new HttpsError(
      "failed-precondition",
      "This conversation needs one new inbound WhatsApp message before Office Suite can send a template.",
    );
  }
  return privatePhone;
}

function isWhatsAppThread(data: Record<string, unknown>): boolean {
  const channel = roleKey(data.sourceChannel ?? data.channel ?? data.provider);
  return channel.includes("whatsapp") || channel.includes("whatchimp") ||
    roleKey(data.threadType).includes("whatsapp");
}

function directSendEnabled(data: Record<string, unknown>): boolean {
  // Per-thread opt-in is deliberate. Existing WhatChimp routing remains the
  // owner until an operator explicitly enables Office Suite direct delivery.
  return data.officeSuiteDirectSendEnabled === true;
}

function timestampMillis(value: unknown): number | null {
  if (value instanceof admin.firestore.Timestamp) return value.toMillis();
  if (value instanceof Date) return value.getTime();
  return null;
}

function serviceWindowOpen(data: Record<string, unknown>): boolean {
  const explicitExpiry = timestampMillis(data.sessionExpiresAt);
  if (explicitExpiry !== null) return explicitExpiry > Date.now();
  const lastInbound = timestampMillis(data.lastCustomerMessageAt);
  // Backward compatibility for legacy threads. Once inbound timestamps are
  // present, the standard 24-hour window is enforced.
  return lastInbound === null || lastInbound + 24 * 60 * 60 * 1000 > Date.now();
}

type GraphMessage = {
  messaging_product: "whatsapp";
  to: string;
  type: "text" | "template";
  text?: {body: string; preview_url: false};
  template?: {
    name: string;
    language: {code: string};
    components?: unknown[];
  };
};

function graphMessage(data: Record<string, unknown>, to: string): GraphMessage {
  const nestedTemplate = data.template && typeof data.template === "object" ?
    data.template as Record<string, unknown> : {};
  const templateName = text(data.templateName ?? nestedTemplate.name);
  if (templateName) {
    const templateLanguage = text(
      data.templateLanguage ?? nestedTemplate.languageCode,
    ) || "en_US";
    const components = Array.isArray(data.templateComponents) ?
      data.templateComponents :
      (Array.isArray(nestedTemplate.components) ? nestedTemplate.components : undefined);
    return {
      messaging_product: "whatsapp",
      to,
      type: "template",
      template: {
        name: templateName,
        language: {code: templateLanguage},
        ...(components ? {components} : {}),
      },
    };
  }
  const body = text(data.text);
  if (!body) {
    throw new HttpsError("invalid-argument", "Reply text or an approved template is required.");
  }
  return {
    messaging_product: "whatsapp",
    to,
    type: "text",
    text: {body, preview_url: false},
  };
}

async function sendGraphMessage(payload: GraphMessage): Promise<string> {
  const token = WHATSAPP_ACCESS_TOKEN.value();
  const phoneNumberId = WHATSAPP_PHONE_NUMBER_ID.value();
  if (!token || !phoneNumberId) {
    throw new HttpsError(
      "failed-precondition",
      "Existing WhatsApp credentials are unavailable to the Support Desk function.",
    );
  }
  const response = await fetch(
    `https://graph.facebook.com/v25.0/${phoneNumberId}/messages`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(payload),
    },
  );
  const result = await response.json() as Record<string, unknown>;
  if (!response.ok) {
    logger.error("Support Desk WhatsApp send failed", {
      status: response.status,
      graphError: result.error,
    });
    throw new HttpsError("unavailable", "WhatsApp could not deliver this message. Try again in WhatChimp.");
  }
  const messages = Array.isArray(result.messages) ? result.messages : [];
  const first = (messages[0] ?? {}) as Record<string, unknown>;
  return text(first.id);
}

export const getSupportWhatsAppCapabilities = onCall(async (request) => {
  await requireSupportUser(request.auth?.uid);
  const threadId = text(request.data?.threadId);
  if (!threadId) {
    throw new HttpsError("invalid-argument", "Thread id is required.");
  }
  const threadSnap = await db.collection("support_threads").doc(threadId).get();
  if (!threadSnap.exists) {
    throw new HttpsError("not-found", "Support thread was not found.");
  }
  const thread = (threadSnap.data() ?? {}) as Record<string, unknown>;
  return {
    provider: "whatchimp_preserved",
    isWhatsAppThread: isWhatsAppThread(thread),
    officeSuiteDirectSendEnabled: directSendEnabled(thread),
    directMetaAvailable: directSendEnabled(thread),
  };
});

export const sendSupportWhatsAppMessage = onCall(
  {secrets: [WHATSAPP_ACCESS_TOKEN, WHATSAPP_PHONE_NUMBER_ID]},
  async (request) => {
    const uid = request.auth?.uid;
    await requireSupportUser(uid);
    const threadId = text(request.data?.threadId);
    const operationId = safeOperationId(request.data?.clientOperationId);
    if (!threadId) {
      throw new HttpsError("invalid-argument", "Thread id is required.");
    }

    const threadRef = db.collection("support_threads").doc(threadId);
    const operationRef = db.collection("support_message_operations")
      .doc(`${uid}_${operationId}`);
    const [threadSnap, operationSnap] = await Promise.all([
      threadRef.get(),
      operationRef.get(),
    ]);
    if (operationSnap.exists) {
      return {...operationSnap.data(), idempotentReplay: true};
    }
    if (!threadSnap.exists) {
      throw new HttpsError("not-found", "Support thread was not found.");
    }
    const thread = (threadSnap.data() ?? {}) as Record<string, unknown>;
    if (!isWhatsAppThread(thread)) {
      throw new HttpsError("failed-precondition", "This is not a WhatsApp support thread.");
    }
    if (!directSendEnabled(thread)) {
      throw new HttpsError(
        "failed-precondition",
        "WhatChimp remains active for this thread. Reply from WhatChimp unless Office Suite direct sending is explicitly enabled.",
      );
    }

    const to = await resolveDestination(threadId, thread);
    const payload = graphMessage((request.data ?? {}) as Record<string, unknown>, to);
    if (payload.type === "text" && !serviceWindowOpen(thread)) {
      throw new HttpsError(
        "failed-precondition",
        "The WhatsApp service window is closed. Send an approved template instead.",
      );
    }
    if (payload.type === "template") {
      const templateName = payload.template?.name ?? "";
      const templateSnap = await db.collection("support_message_templates")
        .doc(templateName).get();
      if (!templateSnap.exists || templateSnap.data()?.status !== "approved") {
        throw new HttpsError(
          "failed-precondition",
          "This WhatsApp template is not approved for Support Desk use.",
        );
      }
    }
    const graphMessageId = await sendGraphMessage(payload);
    const body = payload.type === "text" ? payload.text?.body ?? "" :
      `Template: ${payload.template?.name ?? "approved_template"}`;
    const now = admin.firestore.FieldValue.serverTimestamp();
    const messageRef = threadRef.collection("messages").doc();
    const result = {
      operationId,
      threadId,
      messageId: messageRef.id,
      graphMessageId,
      deliveryStatus: "accepted",
      transport: "meta_direct",
      idempotentReplay: false,
    };
    const batch = db.batch();
    batch.create(messageRef, {
      senderId: uid,
      senderRole: "support",
      text: body,
      channel: "whatsapp",
      transport: "meta_direct",
      deliveryStatus: "accepted",
      providerMessageId: graphMessageId,
      clientOperationId: operationId,
      createdAt: now,
    });
    batch.set(threadRef, {
      lastMessage: body.length > 200 ? `${body.slice(0, 200)}…` : body,
      lastDeliveryStatus: "accepted",
      lastOutboundTransport: "meta_direct",
      updatedAt: now,
    }, {merge: true});
    batch.create(operationRef, {
      ...result,
      staffUid: uid,
      createdAt: now,
    });
    await batch.commit();
    return result;
  },
);
