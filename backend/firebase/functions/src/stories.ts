import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onDocumentCreated, onDocumentDeleted} from "firebase-functions/v2/firestore";
import {onSchedule} from "firebase-functions/v2/scheduler";

const db = admin.firestore();

function trimOrEmpty(value: unknown): string {
  return String(value ?? "").trim();
}

function toDataString(value: unknown): string {
  return trimOrEmpty(value);
}

async function deleteStorageObject(storagePath: string): Promise<void> {
  if (!storagePath) return;
  try {
    // Resolve Storage inside the handler so Firebase function discovery does
    // not require bucket configuration while importing the backend bundle.
    await admin.storage().bucket().file(storagePath).delete({ignoreNotFound: true});
  } catch (error) {
    logger.warn("story storage delete failed", {storagePath, error});
  }
}

async function createNotification(params: {
  targetUserId: string;
  title: string;
  body: string;
  action: string;
  storyId: string;
  ownerId: string;
  senderId: string;
  senderName: string;
}): Promise<void> {
  if (!params.targetUserId || params.targetUserId === params.senderId) return;
  await db.collection("notifications").add({
    targetUserId: params.targetUserId,
    title: params.title,
    message: params.body,
    body: params.body,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    isRead: false,
    type: "story",
    action: params.action,
    storyId: params.storyId,
    ownerId: params.ownerId,
    senderId: params.senderId,
    senderName: params.senderName,
  });
}

export const notifyOnStoryReaction = onDocumentCreated(
  "stories/{storyId}/reactions/{senderId}",
  async (event) => {
    const reactionSnap = event.data;
    if (!reactionSnap) return;
    const storyId = trimOrEmpty(event.params.storyId);
    const storySnap = await db.collection("stories").doc(storyId).get();
    if (!storySnap.exists) return;
    const story = storySnap.data() || {};
    const reaction = reactionSnap.data() as Record<string, unknown>;
    const ownerId = toDataString(story.ownerId);
    const senderId = toDataString(reaction.senderId || event.params.senderId);
    const senderName = toDataString(reaction.senderName) || "Someone";
    const emoji = toDataString(reaction.emoji) || "❤️";
    await createNotification({
      targetUserId: ownerId,
      title: "New story reaction",
      body: `${senderName} reacted to your story ${emoji}`,
      action: "story_reaction",
      storyId,
      ownerId,
      senderId,
      senderName,
    });
  },
);

export const notifyOnStoryReply = onDocumentCreated(
  "storyReplies/{replyId}",
  async (event) => {
    const replySnap = event.data;
    if (!replySnap) return;
    const data = replySnap.data() as Record<string, unknown>;
    const storyId = toDataString(data.storyId);
    const ownerId = toDataString(data.storyOwnerId);
    const senderId = toDataString(data.senderId);
    const senderName = toDataString(data.senderName) || "Someone";
    const message = toDataString(data.message);
    await createNotification({
      targetUserId: ownerId,
      title: "New story reply",
      body: `${senderName} replied: ${message}`,
      action: "story_reply",
      storyId,
      ownerId,
      senderId,
      senderName,
    });
  },
);

export const cleanupDeletedStoryMedia = onDocumentDeleted(
  "stories/{storyId}",
  async (event) => {
    const data = event.data?.data() as Record<string, unknown> | undefined;
    const storagePath = toDataString(data?.mediaPath);
    await deleteStorageObject(storagePath);
  },
);

export const cleanupExpiredStories = onSchedule(
  {
    schedule: "every 60 minutes",
    timeZone: "Asia/Karachi",
    region: "us-central1",
  },
  async () => {
    const now = admin.firestore.Timestamp.now();
    const expired = await db
      .collection("stories")
      .where("expiresAt", "<=", now)
      .limit(100)
      .get();

    if (expired.empty) {
      logger.info("cleanupExpiredStories: nothing to remove");
      return;
    }

    const batch = db.batch();
    for (const doc of expired.docs) {
      const data = doc.data();
      await deleteStorageObject(toDataString(data.mediaPath));
      batch.delete(doc.ref);
    }
    await batch.commit();
    logger.info("cleanupExpiredStories: removed stories", {
      count: expired.docs.length,
    });
  },
);
