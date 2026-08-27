import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

const SUPPORT_MESSAGE_LIMIT = 200;

function trimOrEmpty(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function normalizeRoleKey(raw: unknown): string {
  return trimOrEmpty(raw).toLowerCase().replace(/[_\-\s]+/g, "");
}

function hasFabricatorRole(data: Record<string, unknown>): boolean {
  if (normalizeRoleKey(data.role) === "fabricator") {
    return true;
  }
  const roles = data.roles;
  if (!Array.isArray(roles)) {
    return false;
  }
  return roles.some((entry) => normalizeRoleKey(entry) === "fabricator");
}

function hasArchitectRole(data: Record<string, unknown>): boolean {
  if (normalizeRoleKey(data.role) === "architect") return true;
  const roles = data.roles;
  return Array.isArray(roles) &&
    roles.some((entry) => normalizeRoleKey(entry) === "architect");
}

function ensureAuthenticatedCaller(
  context: functions.https.CallableContext,
): string {
  const uid = trimOrEmpty(context.auth?.uid);
  if (!uid) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "You must be signed in to use fabricator support.",
    );
  }
  return uid;
}

async function resolveProviderRole(uid: string): Promise<"fabricator" | "architect"> {
  const [userSnap, fabricatorSnap] = await Promise.all([
    db.collection("users").doc(uid).get(),
    db.collection("fabricators").doc(uid).get(),
  ]);

  const userData = (userSnap.data() || {}) as Record<string, unknown>;
  if (hasFabricatorRole(userData) || fabricatorSnap.exists) {
    return "fabricator";
  }
  if (hasArchitectRole(userData)) {
    return "architect";
  }

  throw new functions.https.HttpsError(
    "permission-denied",
    "This signed-in account is not allowed to open provider support.",
  );
}

async function ensureSupportThread(
  uid: string,
  role: "fabricator" | "architect",
): Promise<string> {
  const threadId = `${role}_support_${uid}`;
  const threadRef = db.collection("support_threads").doc(threadId);
  const snap = await threadRef.get();

  const basePayload: Record<string, unknown> = {
    threadType: `${role}_support`,
    requesterRole: role,
    ...(role === "architect" ? {architectId: uid} : {fabricatorId: uid}),
    participants: [uid],
    status: "open",
    subject: role === "architect" ? "Architect Support" : "Fabricator Support",
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  if (!snap.exists) {
    await threadRef.set({
      ...basePayload,
      lastMessage: "",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
    return threadId;
  }

  await threadRef.set(basePayload, {merge: true});
  return threadId;
}

function timestampToMillis(value: unknown): number | null {
  if (value instanceof admin.firestore.Timestamp) {
    return value.toMillis();
  }
  if (value instanceof Date) {
    return value.getTime();
  }
  return null;
}

export const ensureFabricatorSupportThread = functions.https.onCall(
  async (_data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const role = await resolveProviderRole(uid);
    const threadId = await ensureSupportThread(uid, role);
    functions.logger.info("ensureFabricatorSupportThread", {uid, threadId});
    return {threadId};
  },
);

export const getFabricatorSupportThread = functions.https.onCall(
  async (_data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const role = await resolveProviderRole(uid);

    const threadId = await ensureSupportThread(uid, role);
    const threadRef = db.collection("support_threads").doc(threadId);
    const [threadSnap, messagesSnap] = await Promise.all([
      threadRef.get(),
      threadRef
        .collection("messages")
        .orderBy("createdAt", "asc")
        .limit(SUPPORT_MESSAGE_LIMIT)
        .get(),
    ]);

    const threadData = (threadSnap.data() || {}) as Record<string, unknown>;
    const messages = messagesSnap.docs.map((doc) => {
      const data = (doc.data() || {}) as Record<string, unknown>;
      return {
        id: doc.id,
        senderId: trimOrEmpty(data.senderId),
        text: trimOrEmpty(data.text),
        createdAtMillis: timestampToMillis(data.createdAt),
      };
    });

    return {
      threadId,
      lastMessage: trimOrEmpty(threadData.lastMessage),
      updatedAtMillis: timestampToMillis(threadData.updatedAt),
      messages,
    };
  },
);

export const sendFabricatorSupportMessage = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    const role = await resolveProviderRole(uid);

    const text = trimOrEmpty(data?.text);
    if (!text) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Support message text is required.",
      );
    }

    const threadId = await ensureSupportThread(uid, role);
    const threadRef = db.collection("support_threads").doc(threadId);
    const messageRef = threadRef.collection("messages").doc();
    const shortText = text.length > 200 ? `${text.slice(0, 200)}…` : text;
    const batch = db.batch();

    batch.set(messageRef, {
      senderId: uid,
      text,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      threadType: `${role}_support`,
      requesterRole: role,
      ...(role === "architect" ? {architectId: uid} : {fabricatorId: uid}),
      participants: [uid],
      status: "open",
      subject: role === "architect" ? "Architect Support" : "Fabricator Support",
      lastMessage: shortText,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});

    await batch.commit();
    functions.logger.info("sendFabricatorSupportMessage", {
      uid,
      threadId,
      messageId: messageRef.id,
    });
    return {
      threadId,
      messageId: messageRef.id,
    };
  },
);
