import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onSchedule} from "firebase-functions/v2/scheduler";

// Conservatively retain these roots when an owner has published products. Older
// publications may still reference portfolio/project assets rather than designs.
export const PUBLISHED_MEDIA_ROOTS = [
  "architect_designs", "architect_portfolio", "architect_projects",
] as const;
const PUBLISHED_MEDIA_RETENTION_DAYS = 90;

export async function retainPublishedMedia(
  db: admin.firestore.Firestore,
  uid: string,
): Promise<boolean> {
  const hold = db.collection("account_deletion_media_holds").doc(uid);
  let cursor: admin.firestore.QueryDocumentSnapshot | undefined;
  let retained = false;
  while (true) {
    let query = db.collection("inspiration_gallery").where("uid", "==", uid)
      .orderBy(admin.firestore.FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) break;
    const batch = db.batch();
    batch.set(hold, {
      status: "manual_review", policy: "published_media_90_day_retention",
      preservedStoragePrefixes: PUBLISHED_MEDIA_ROOTS.map((root) => `${root}/${uid}/`),
      lastInventoryAt: admin.firestore.FieldValue.serverTimestamp(),
      expiresAt: admin.firestore.Timestamp.fromMillis(
        Date.now() + PUBLISHED_MEDIA_RETENTION_DAYS * 24 * 60 * 60 * 1000,
      ),
    }, {merge: true});
    for (const product of page.docs) {
      batch.set(hold.collection("products").doc(product.id), {
        productPath: product.ref.path,
        retainedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    retained = true;
    cursor = page.docs[page.docs.length - 1];
  }
  // A retry must honor an existing hold even if a moderator subsequently hides
  // or moves the published record. Only manual review can release the hold.
  return retained || (await hold.get()).exists;
}

export const cleanupExpiredPublishedMediaHolds = onSchedule(
  {schedule: "every day 04:30", timeZone: "Asia/Karachi"},
  async () => {
    const expired = await dbForCleanup()
      .collection("account_deletion_media_holds")
      .where("expiresAt", "<=", admin.firestore.Timestamp.now())
      .limit(50)
      .get();
    for (const hold of expired.docs) {
      // The deadline starts review, not deletion: paid assets can reference
      // these originals long after the seller's account has been removed.
      await hold.ref.set({
        status: "manual_review",
        reviewDueAt: hold.data().expiresAt,
        expiresAt: admin.firestore.FieldValue.delete(),
        reviewRequestedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, {merge: true});
      logger.info("Published media hold requires retention review", {holdId: hold.id});
    }
  },
);

function dbForCleanup(): admin.firestore.Firestore {
  return admin.firestore();
}
