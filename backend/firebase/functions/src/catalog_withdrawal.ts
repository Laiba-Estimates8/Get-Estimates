import * as admin from "firebase-admin";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {canUploadCatalogDraft} from "./catalog_draft_media";

// Withdrawal is not erasure: orders and saved assets keep their document/media references.
export async function withdrawCatalogListingForReviewer(uid: string, source: string, id: string, verifiedLegacyReviewer = false): Promise<void> {
  if (!["products", "inspiration_gallery"].includes(source) || !/^[A-Za-z0-9_-]{1,160}$/.test(id)) {
    throw new HttpsError("invalid-argument", "Choose a valid catalog listing.");
  }
  const db = admin.firestore();
  await db.runTransaction(async (tx) => {
    const reviewer = await tx.get(db.doc(`users/${uid}`));
    if (!verifiedLegacyReviewer && !canUploadCatalogDraft(uid, reviewer.data() ?? {})) {
      throw new HttpsError("permission-denied", "Catalog reviewer access is required.");
    }
    const sourceRef = db.collection(source).doc(id);
    const snapshot = await tx.get(sourceRef);
    if (!snapshot.exists) throw new HttpsError("not-found", "Listing not found.");
    const productId = source === "products" ? id : String(snapshot.data()?.productId ?? "");
    if (productId && !/^[A-Za-z0-9_-]{1,160}$/.test(productId)) {
      throw new HttpsError("failed-precondition", "The product link needs review.");
    }
    const records = new Map<string, admin.firestore.DocumentSnapshot>([[sourceRef.path, snapshot]]);
    if (productId) {
      const product = await tx.get(db.doc(`products/${productId}`));
      if (product.exists) records.set(product.ref.path, product);
      const mirrors = await tx.get(db.collection("inspiration_gallery").where("productId", "==", productId).limit(201));
      if (mirrors.size > 200) throw new HttpsError("failed-precondition", "This listing needs a catalog maintenance review.");
      for (const mirror of mirrors.docs) records.set(mirror.ref.path, mirror);
    }
    const now = admin.firestore.FieldValue.serverTimestamp();
    for (const record of records.values()) {
      tx.update(record.ref, {status: "deleted", active: false, deletedByUid: uid,
        deletedAt: record.data()?.deletedAt ?? now, updatedAt: now});
      const prefix = record.ref.parent.id === "products" ? "product" : "gallery";
      tx.delete(db.doc(`inspiration_feed/${prefix}_${record.id}`));
    }
    tx.set(db.doc("catalog_state/current"), {updatedAt: now});
  });
}

export const withdrawCatalogListing = onCall(async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in to manage catalog listings.");
  await withdrawCatalogListingForReviewer(request.auth.uid,
    String(request.data?.sourceCollection ?? ""), String(request.data?.documentId ?? ""),
    request.auth.token.email_verified === true && request.auth.token.email === "davidfromkba@gmail.com");
  return {deleted: true};
});
