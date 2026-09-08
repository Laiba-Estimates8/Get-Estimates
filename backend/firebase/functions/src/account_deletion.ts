import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {PUBLISHED_MEDIA_ROOTS, retainPublishedMedia} from "./published_media_retention";
import {createHash} from "node:crypto";
import {canClaimAccountDeletion} from "./account_deletion_state";

const db = admin.firestore();
const ownerTrace = (uid: string) => createHash("sha256").update(uid).digest("hex").slice(0, 12);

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
  {collection: "content_reports", field: "reporterId"},
  {collection: "user_blocks", field: "blockerId"},
  {collection: "user_blocks", field: "blockedId"},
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
  "architects/credentials_leased",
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

async function deleteStorageForUser(uid: string, retainPublished: boolean): Promise<void> {
  const bucket = admin.storage().bucket();
  for (const root of STORAGE_PREFIXES) {
    if (retainPublished && PUBLISHED_MEDIA_ROOTS.some((item) => item === root)) continue;
    await bucket.deleteFiles({prefix: `${root}/${uid}/`});
  }
}

async function markDeletedKycLeaseOwner(uid: string): Promise<void> {
  let cursor: admin.firestore.QueryDocumentSnapshot | undefined;
  while (true) {
    let query = db.collection("designer_kyc_upload_leases").where("ownerUid", "==", uid)
      .orderBy(admin.firestore.FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) return;
    const batch = db.batch();
    for (const lease of page.docs) {
      batch.update(lease.ref, {accountDeletedAt: admin.firestore.FieldValue.serverTimestamp()});
    }
    await batch.commit();
    cursor = page.docs[page.docs.length - 1];
  }
}

async function purgeUser(uid: string): Promise<void> {
  const userRef = db.collection("users").doc(uid);
  const claimed = await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(userRef);
    const data = snapshot.data();
    if (!canClaimAccountDeletion(data, Date.now())) return false;
    if (data!.accountDeletionProcessingAt == null) {
      transaction.update(userRef, {
        accountDeletionProcessingAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
    return true;
  });
  if (!claimed) return;

  const removedByCollection: Record<string, number> = {};
  // Inventory first. Any failure stops cleanup; published media is never part
  // of automatic account-deletion garbage collection.
  const retainPublished = await retainPublishedMedia(db, uid);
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

  // Keep lease states/tombstones so late resumable uploads can still be swept.
  await markDeletedKycLeaseOwner(uid);
  await deleteStorageForUser(uid, retainPublished);
  try {
    await admin.auth().deleteUser(uid);
  } catch (error) {
    const code = (error as {code?: string})?.code ?? "";
    if (code !== "auth/user-not-found") throw error;
  }
  // Preserve the processing marker if Auth cleanup fails so a later scan can
  // retry and a login cannot restore a partially deleted account.
  await db.recursiveDelete(userRef);

  logger.info("Account deletion completed", {ownerTrace: ownerTrace(uid), removedByCollection});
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
        const rawCode = (error as {code?: unknown})?.code;
        const errorCode = typeof rawCode === "string" && /^[a-z0-9_/-]{1,80}$/i.test(rawCode)
          ? rawCode : "cleanup_failed";
        logger.error("Account deletion failed", {ownerTrace: ownerTrace(document.id), errorCode});
        await document.ref.set(
          {
            accountDeletionLastErrorAt: admin.firestore.FieldValue.serverTimestamp(),
            accountDeletionLastError: errorCode,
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
