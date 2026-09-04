import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onSchedule} from "firebase-functions/v2/scheduler";

const db = admin.firestore();

type OwnerQuery = {
  collection: string;
  field: string;
};

const OWNER_QUERIES: OwnerQuery[] = [
  {collection: "saved_estimates", field: "userId"},
  {collection: "notifications", field: "targetUserId"},
  {collection: "bid_projects", field: "homeownerId"},
  {collection: "support_threads", field: "homeownerId"},
  {collection: "fabricator_public_threads", field: "homeownerId"},
  {collection: "fabricator_public_threads", field: "fabricatorId"},
  {collection: "fabricator_public_reviews", field: "homeownerId"},
  {collection: "fabricator_public_reviews", field: "fabricatorId"},
  {collection: "fabricator_homeowner_reviews", field: "homeownerId"},
  {collection: "fabricator_homeowner_reviews", field: "fabricatorId"},
  {collection: "fabricator_subscription_payment_requests", field: "fabricatorId"},
  {collection: "stories", field: "ownerId"},
  {collection: "storyReplies", field: "senderId"},
  {collection: "storyReports", field: "reporterId"},
  {collection: "qr_users", field: "userId"},
  {collection: "homeowner_purchase_orders", field: "ownerUid"},
  {collection: "homeowner_purchase_order_events", field: "ownerUid"},
  {collection: "architect_inquiries", field: "homeownerUid"},
  {collection: "architect_inquiries", field: "architectUid"},
  {collection: "product_drafts", field: "uid"},
];

const USER_DOCUMENTS = [
  "fabricators",
  "fabricators_verification",
  "fabricator_subscriptions",
  "qr_users",
  "architect_verification",
  "architect_public_profiles",
  "architect_subscriptions",
] as const;

const STORAGE_PREFIXES = [
  "homeowners/profile_photos",
  "fabricators/profile_photos",
  "fabricators/verification",
  "fabricators/subscriptions",
  "homeowners/purchase_orders/payment_proofs",
  "architects/credentials",
  "architect_profile_images",
  "architect_portfolio",
  "architect_projects",
] as const;

async function deleteOwnerQuery(query: OwnerQuery, uid: string): Promise<number> {
  let removed = 0;
  while (true) {
    const snapshot = await db
      .collection(query.collection)
      .where(query.field, "==", uid)
      .limit(100)
      .get();
    if (snapshot.empty) return removed;
    for (const document of snapshot.docs) {
      await db.recursiveDelete(document.ref);
      removed += 1;
    }
  }
}

async function deleteStorageForUser(uid: string): Promise<void> {
  const bucket = admin.storage().bucket();
  for (const root of STORAGE_PREFIXES) {
    await bucket.deleteFiles({prefix: `${root}/${uid}/`});
  }
}

async function purgeUser(uid: string): Promise<void> {
  const userRef = db.collection("users").doc(uid);
  await userRef.set(
    {
      accountDeletionProcessingAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    {merge: true},
  );

  const removedByCollection: Record<string, number> = {};
  for (const ownerQuery of OWNER_QUERIES) {
    const removed = await deleteOwnerQuery(ownerQuery, uid);
    removedByCollection[`${ownerQuery.collection}.${ownerQuery.field}`] = removed;
  }

  // The homeowner support id is deterministic, including for older rows that
  // predate the homeownerId field.
  await db.recursiveDelete(db.collection("support_threads").doc(`homeowner_support_${uid}`));

  for (const collection of USER_DOCUMENTS) {
    await db.recursiveDelete(db.collection(collection).doc(uid));
  }

  await deleteStorageForUser(uid);
  await db.recursiveDelete(userRef);

  try {
    await admin.auth().deleteUser(uid);
  } catch (error) {
    const code = (error as {code?: string})?.code ?? "";
    if (code !== "auth/user-not-found") throw error;
  }

  logger.info("Account deletion completed", {uid, removedByCollection});
}

/**
 * Completes user-requested deletion after the seven-day recovery window.
 * A successful login clears the pending state in otp_auth.ts before this runs.
 */
export const cleanupScheduledAccountDeletions = onSchedule(
  {
    schedule: "every 60 minutes",
    timeZone: "Asia/Karachi",
    region: "us-central1",
    timeoutSeconds: 540,
    memory: "512MiB",
  },
  async () => {
    const now = admin.firestore.Timestamp.now();
    const due = await db
      .collection("users")
      .where("accountDeletionScheduledFor", "<=", now)
      .limit(50)
      .get();

    const pending = due.docs.filter(
      (document) => String(document.data().accountStatus ?? "") === "pending_deletion",
    );

    for (const document of pending) {
      try {
        await purgeUser(document.id);
      } catch (error) {
        logger.error("Account deletion failed", {uid: document.id, error});
        await document.ref.set(
          {
            accountDeletionLastErrorAt: admin.firestore.FieldValue.serverTimestamp(),
            accountDeletionLastError: String(error).slice(0, 500),
          },
          {merge: true},
        );
      }
    }

    logger.info("Scheduled account deletion scan completed", {
      due: due.size,
      pending: pending.length,
    });
  },
);
