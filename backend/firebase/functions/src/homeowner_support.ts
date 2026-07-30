import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

const SUPPORT_THREAD_PREFIX = "homeowner_support_";
const SUPPORT_MESSAGE_LIMIT = 200;

function trimOrEmpty(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function normalizeRoleKey(raw: unknown): string {
  return trimOrEmpty(raw).toLowerCase().replace(/[_\-\s]+/g, "");
}

function hasHomeownerRole(data: Record<string, unknown>): boolean {
  if (normalizeRoleKey(data.role) === "homeowner") {
    return true;
  }
  const roles = data.roles;
  if (!Array.isArray(roles)) {
    return false;
  }
  return roles.some((entry) => normalizeRoleKey(entry) === "homeowner");
}

function ensureAuthenticatedCaller(
  context: functions.https.CallableContext,
): string {
  const uid = trimOrEmpty(context.auth?.uid);
  if (!uid) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "You must be signed in to use homeowner support.",
    );
  }
  return uid;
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

async function assertHomeownerSupportCaller(uid: string): Promise<void> {
  const userSnap = await db.collection("users").doc(uid).get();
  const userData = (userSnap.data() || {}) as Record<string, unknown>;
  if (hasHomeownerRole(userData)) {
    return;
  }

  throw new functions.https.HttpsError(
    "permission-denied",
    "This signed-in account is not allowed to open homeowner support.",
  );
}

async function ensureSupportThread(uid: string): Promise<string> {
  const threadId = `${SUPPORT_THREAD_PREFIX}${uid}`;
  const threadRef = db.collection("support_threads").doc(threadId);
  const snap = await threadRef.get();

  const basePayload: Record<string, unknown> = {
    threadType: "homeowner_support",
    requesterRole: "homeowner",
    homeownerId: uid,
    participants: [uid],
    status: "open",
    subject: "Homeowner Support",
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

function mapDesignSuggestions(raw: unknown): Array<Record<string, unknown>> {
  if (!Array.isArray(raw)) {
    return [];
  }
  return raw
    .filter((entry) => entry && typeof entry === "object" && !Array.isArray(entry))
    .map((entry) => ({...(entry as Record<string, unknown>)}));
}

export const ensureHomeownerSupportThread = functions.https.onCall(
  async (_data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    await assertHomeownerSupportCaller(uid);
    const threadId = await ensureSupportThread(uid);
    functions.logger.info("ensureHomeownerSupportThread", {uid, threadId});
    return {threadId};
  },
);

export const getHomeownerSupportThread = functions.https.onCall(
  async (_data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    await assertHomeownerSupportCaller(uid);

    const threadId = await ensureSupportThread(uid);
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
        designSuggestions: mapDesignSuggestions(data.designSuggestions),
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

export const sendHomeownerSupportMessage = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    await assertHomeownerSupportCaller(uid);

    const text = trimOrEmpty(data?.text);
    if (!text) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Support message text is required.",
      );
    }

    const threadId = await ensureSupportThread(uid);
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
      threadType: "homeowner_support",
      requesterRole: "homeowner",
      homeownerId: uid,
      participants: [uid],
      status: "open",
      subject: "Homeowner Support",
      lastMessage: shortText,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});

    await batch.commit();
    functions.logger.info("sendHomeownerSupportMessage", {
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

export const persistHomeownerSupportAiReply = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    await assertHomeownerSupportCaller(uid);

    const text = trimOrEmpty(data?.text);
    const rawSuggestions = data?.designSuggestions;
    const designSuggestions = mapDesignSuggestions(rawSuggestions);
    if (!text) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "AI reply text is required.",
      );
    }

    const threadId = await ensureSupportThread(uid);
    const threadRef = db.collection("support_threads").doc(threadId);
    const messageRef = threadRef.collection("messages").doc();
    const shortText = text.length > 200 ? `${text.slice(0, 200)}…` : text;
    const batch = db.batch();

    batch.set(messageRef, {
      senderId: "support_ai",
      text,
      ...(designSuggestions.length > 0 ? {designSuggestions} : {}),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    batch.set(threadRef, {
      threadType: "homeowner_support",
      requesterRole: "homeowner",
      homeownerId: uid,
      participants: [uid],
      status: "open",
      subject: "Homeowner Support",
      lastMessage: shortText,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});

    await batch.commit();
    return {
      threadId,
      messageId: messageRef.id,
    };
  },
);

export const persistHomeownerSupportFallbackAiReply = functions.https.onCall(
  async (data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    await assertHomeownerSupportCaller(uid);

    const text = trimOrEmpty(data?.text);
    if (!text) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        "Fallback reply text is required.",
      );
    }

    const threadId = await ensureSupportThread(uid);
    const threadRef = db.collection("support_threads").doc(threadId);
    const messageRef = threadRef.collection("messages").doc();

    await messageRef.set({
      senderId: "support_ai",
      text,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    await threadRef.set({
      threadType: "homeowner_support",
      requesterRole: "homeowner",
      homeownerId: uid,
      participants: [uid],
      status: "open",
      subject: "Homeowner Support",
      lastMessage: text.length > 200 ? `${text.slice(0, 200)}…` : text,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});

    return {
      threadId,
      messageId: messageRef.id,
    };
  },
);
