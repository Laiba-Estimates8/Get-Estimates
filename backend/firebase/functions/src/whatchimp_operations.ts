import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {defineSecret} from "firebase-functions/params";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {reconcileBotOperation} from "./whatchimp_bot_maintenance";
import {saveInquiryForm, updateInquiry} from "./whatchimp_lead_service";

const WHATCHIMP_API_TOKEN = defineSecret("WHATCHIMP_API_TOKEN");
const WHATSAPP_PHONE_NUMBER_ID = defineSecret("WHATSAPP_PHONE_NUMBER_ID");
const API_BASE = "https://app.whatchimp.com/api/v1";
const db = admin.firestore();

const supportRoles = new Set([
  "superadmin", "super_admin", "cto", "operationsmanager",
  "admin", "support", "cx",
]);

export const updateWhatChimpLead = onCall(async request=>{
  await requireSupportUser(request.auth?.uid);
  try {
    await updateInquiry(text(request.data?.leadId,40),text(request.data?.stage,40),request.auth!.uid,
      request.data?.visitAt, text(request.data?.assignedTo,128)||undefined);
    return {ok:true};
  } catch(error) {throw new HttpsError("failed-precondition",error instanceof Error?error.message:"lead_update_failed");}
});
export const importWhatChimpLeadForm = onCall(async request=>{
  await requireSupportUser(request.auth?.uid);
  try {
    await saveInquiryForm(text(request.data?.threadId,80),text(request.data?.formId,100),request.data?.fields || {},request.auth!.uid);
    return {ok:true};
  } catch(error) {throw new HttpsError("failed-precondition",error instanceof Error?error.message:"form_import_failed");}
});

function text(value: unknown, maxLength = 4000): string {
  return typeof value === "string" ? value.trim().slice(0, maxLength) : "";
}

function roleKey(value: unknown): string {
  return text(value).toLowerCase().replace(/[\s-]+/g, "");
}

async function requireSupportUser(uid: string | undefined): Promise<void> {
  if (!uid) throw new HttpsError("unauthenticated", "Sign in again to continue.");
  const snap = await db.collection("users").doc(uid).get();
  const data = (snap.data() ?? {}) as Record<string, unknown>;
  const roles = [data.role, ...(Array.isArray(data.roles) ? data.roles : [])]
    .map(roleKey).filter(Boolean);
  if (!snap.exists || !roles.some((role) => supportRoles.has(role))) {
    throw new HttpsError("permission-denied", "A Support Desk account is required.");
  }
}

export const reviewWhatChimpBotOperation=onCall(async request=>{
  await requireSupportUser(request.auth?.uid);
  try {
    await reconcileBotOperation(text(request.data?.operationId,100),text(request.data?.outcome,20),request.auth!.uid,text(request.data?.note,1000));
    return {ok:true};
  } catch {
    throw new HttpsError("failed-precondition","Provide an operation awaiting review, an accepted/not_sent outcome and a review note.");
  }
});

function secretConfig(): {apiToken: string; phoneNumberId: string} {
  const apiToken = WHATCHIMP_API_TOKEN.value();
  const phoneNumberId = WHATSAPP_PHONE_NUMBER_ID.value();
  if (!apiToken || !phoneNumberId) {
    throw new HttpsError(
      "failed-precondition",
      "WhatChimp operations credentials have not been configured in Firebase.",
    );
  }
  return {apiToken, phoneNumberId};
}

async function providerPost(
  path: string,
  fields: Record<string, string>,
): Promise<Record<string, unknown>> {
  const {apiToken} = secretConfig();
  const body = new URLSearchParams({apiToken, ...fields});
  const response = await fetch(`${API_BASE}${path}`, {
    method: "POST",
    headers: {Accept: "application/json", "Content-Type": "application/x-www-form-urlencoded"},
    body,
  });
  const payload = await response.json().catch(() => ({})) as Record<string, unknown>;
  if (!response.ok || String(payload.status ?? "0") !== "1") {
    logger.warn("WhatChimp operation failed", {
      path,
      status: response.status,
      providerMessage: text(payload.message, 300),
    });
    throw new HttpsError("unavailable", text(payload.message, 300) || "WhatChimp operation failed.");
  }
  return payload;
}

function rows(payload: Record<string, unknown>): Array<Record<string, unknown>> {
  return Array.isArray(payload.message) ?
    payload.message.filter((item): item is Record<string, unknown> =>
      Boolean(item) && typeof item === "object") : [];
}

function safeRows(
  payload: Record<string, unknown>,
  allowed: string[],
  limit = 250,
): Array<Record<string, unknown>> {
  return rows(payload).slice(0, limit).map((row) => Object.fromEntries(
    allowed.filter((key) => row[key] !== undefined).map((key) => [key, row[key]]),
  ));
}

async function destinationFor(threadId: string): Promise<string> {
  const snap = await db.collection("support_provider_destinations").doc(threadId).get();
  const digits = text(snap.data()?.phoneE164, 20).replace(/\D/g, "");
  if (!/^\d{10,15}$/.test(digits)) {
    throw new HttpsError(
      "failed-precondition",
      "This conversation needs one new inbound WhatsApp message before Office Suite can reply through WhatChimp.",
    );
  }
  return digits;
}

function safeOperationId(value: unknown): string {
  const id = text(value, 96).replace(/[^a-zA-Z0-9_-]/g, "");
  if (id.length < 12) throw new HttpsError("invalid-argument", "A valid operation id is required.");
  return id;
}

export const getWhatChimpOperationsSnapshot = onCall(
  {secrets: [WHATCHIMP_API_TOKEN, WHATSAPP_PHONE_NUMBER_ID]},
  async (request) => {
    await requireSupportUser(request.auth?.uid);
    const {phoneNumberId} = secretConfig();
    const common = {phone_number_id: phoneNumberId};
    const results = await Promise.allSettled([
      providerPost("/users/team-member/list", {}),
      providerPost("/whatsapp/get/template/list", common),
      providerPost("/whatsapp/get/bot-flow-list", common),
      providerPost("/whatsapp/subscriber/list", {...common, limit: "100", offset: "1", orderBy: "0"}),
      providerPost("/label/list", {}),
      providerPost("/whatsapp/subscriber/sequence/list", common),
      providerPost("/whatsapp/subscriber/custom-fields/list", common),
      providerPost("/whatsapp/catalog/list", {}),
    ]);
    const value = (index: number): Record<string, unknown> =>
      results[index].status === "fulfilled" ? results[index].value : {status: "0", message: []};
    const failures = results.reduce<number[]>((list, item, index) => {
      if (item.status === "rejected") list.push(index);
      return list;
    }, []);
    return {
      connected: failures.length < results.length,
      partial: failures.length > 0,
      failedAreas: failures,
      teamMembers: safeRows(value(0), ["id", "name", "role", "status"]),
      templates: safeRows(value(1), ["id", "name", "template_name", "category", "status", "language"]),
      botFlows: safeRows(value(2), ["id", "unique_id", "reference_name", "name", "status"]),
      subscribers: safeRows(value(3), ["id", "subscriber_id", "name", "first_name", "last_name", "status", "subscribed"], 100),
      labels: safeRows(value(4), ["id", "label_name", "name", "status"]),
      sequences: safeRows(value(5), ["id", "campaign_name", "name", "status"]),
      customFields: safeRows(value(6), ["id", "field_name", "name", "type", "status"]),
      catalogs: safeRows(value(7), ["id", "name", "catalog_name", "status"]),
      refreshedAt: Date.now(),
    };
  },
);

export const sendWhatChimpSupportMessage = onCall(
  {secrets: [WHATCHIMP_API_TOKEN, WHATSAPP_PHONE_NUMBER_ID]},
  async (request) => {
    const uid = request.auth?.uid;
    await requireSupportUser(uid);
    const threadId = text(request.data?.threadId, 180);
    const message = text(request.data?.text, 4000);
    const operationId = safeOperationId(request.data?.clientOperationId);
    if (!threadId || !message) {
      throw new HttpsError("invalid-argument", "Thread id and reply text are required.");
    }
    const operationRef = db.collection("support_message_operations").doc(`${uid}_${operationId}`);
    const replay = await operationRef.get();
    if (replay.exists) return {...replay.data(), idempotentReplay: true};

    const threadRef = db.collection("support_threads").doc(threadId);
    const threadSnap = await threadRef.get();
    if (!threadSnap.exists) throw new HttpsError("not-found", "Support thread was not found.");
    const thread = (threadSnap.data() ?? {}) as Record<string, unknown>;
    const channel = roleKey(thread.sourceChannel ?? thread.threadType);
    if (!channel.includes("whatsapp") && !channel.includes("whatchimp")) {
      throw new HttpsError("failed-precondition", "This is not a WhatChimp conversation.");
    }
    const expiry = thread.sessionExpiresAt instanceof admin.firestore.Timestamp ?
      thread.sessionExpiresAt.toMillis() : null;
    if (expiry !== null && expiry <= Date.now()) {
      throw new HttpsError("failed-precondition", "The WhatsApp service window is closed. Use an approved template.");
    }
    const phoneNumber = await destinationFor(threadId);
    const {phoneNumberId} = secretConfig();
    const provider = await providerPost("/whatsapp/send", {
      phone_number_id: phoneNumberId,
      phone_number: phoneNumber,
      message,
    });
    const providerMessageId = text(provider.wa_message_id, 220);
    const now = admin.firestore.FieldValue.serverTimestamp();
    const messageRef = threadRef.collection("messages").doc();
    const result = {
      operationId, threadId, messageId: messageRef.id,
      providerMessageId, deliveryStatus: "accepted",
      transport: "whatchimp", idempotentReplay: false,
    };
    const batch = db.batch();
    batch.create(messageRef, {
      senderId: uid, senderRole: "support", senderType: "agent",
      text: message, sourceChannel: "whatchimp", transport: "whatchimp",
      deliveryStatus: "accepted", providerMessageId, clientOperationId: operationId,
      createdAt: now,
    });
    batch.set(threadRef, {
      lastMessage: message.length > 200 ? `${message.slice(0, 200)}…` : message,
      lastDeliveryStatus: "accepted", lastOutboundTransport: "whatchimp",
      handlingMode: "human", botReplyEnabled: false, aiReplyEnabled: false,
      updatedAt: now,
    }, {merge: true});
    batch.create(operationRef, {...result, staffUid: uid, createdAt: now});
    await batch.commit();
    return result;
  },
);

export const runWhatChimpSubscriberAction = onCall(
  {secrets: [WHATCHIMP_API_TOKEN, WHATSAPP_PHONE_NUMBER_ID]},
  async (request) => {
    await requireSupportUser(request.auth?.uid);
    const threadId = text(request.data?.threadId, 180);
    const action = text(request.data?.action, 50);
    if (!threadId) {
      throw new HttpsError("invalid-argument", "Thread id is required.");
    }
    const phoneNumber = await destinationFor(threadId);
    const {phoneNumberId} = secretConfig();
    const base = {phone_number_id: phoneNumberId, phone_number: phoneNumber};
    const allowed: Record<string, {path: string; fields: Record<string, string>}> = {
      resolve: {path: "/whatsapp/subscriber/chat/mark-conversation", fields: {action: "resolved"}},
      reopen: {path: "/whatsapp/subscriber/chat/mark-conversation", fields: {action: "open"}},
      resetInput: {path: "/whatsapp/subscriber/reset/user-input-flow", fields: {}},
      addNote: {path: "/whatsapp/subscriber/chat/add-notes", fields: {note: text(request.data?.note, 1000)}},
      assignTeam: {path: "/whatsapp/subscriber/chat/assign-to-team-member", fields: {team_member_id: text(request.data?.teamMemberId, 40)}},
      assignLabels: {path: "/whatsapp/subscriber/chat/assign-labels", fields: {label_ids: text(request.data?.labelIds, 500)}},
      removeLabels: {path: "/whatsapp/subscriber/chat/remove-labels", fields: {label_ids: text(request.data?.labelIds, 500)}},
      assignSequence: {path: "/whatsapp/subscriber/chat/assign-sequence", fields: {sequence_ids: text(request.data?.sequenceIds, 500)}},
      removeSequence: {path: "/whatsapp/subscriber/chat/remove-sequence", fields: {sequence_ids: text(request.data?.sequenceIds, 500)}},
      triggerBot: {path: "/whatsapp/trigger-bot", fields: {bot_flow_unique_id: text(request.data?.botFlowUniqueId, 120)}},
    };
    const operation = allowed[action];
    if (!operation || Object.values(operation.fields).some((value) => !value)) {
      throw new HttpsError("invalid-argument", "The requested WhatChimp action is incomplete or unsupported.");
    }
    const provider = await providerPost(operation.path, {...base, ...operation.fields});
    const sharedUpdate=action==="assignTeam"?{handlingMode:"human",botReplyEnabled:false,aiReplyEnabled:false,assignmentStatus:"assigned"}:
      action==="resolve"?{status:"closed"}:action==="reopen"?{status:"open",handlingMode:"human",botReplyEnabled:false,aiReplyEnabled:false}:null;
    if(sharedUpdate) await db.collection("support_threads").doc(threadId).set({...sharedUpdate,updatedAt:admin.firestore.FieldValue.serverTimestamp()},{merge:true});
    return {ok: true, action, message: text(provider.message, 300)};
  },
);
