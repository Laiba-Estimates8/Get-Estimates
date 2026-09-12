import * as admin from "firebase-admin";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {canDeleteDesignerListing, designerListingOwner} from "./designer_listing_policy";

// Tombstones serialize deletion against Admin publish and preserve purchased media.
export async function deleteDesignerListingForOwner(uid: string, source: string, id: string): Promise<void> {
  if (!["product_drafts", "drafts"].includes(source) || !/^[A-Za-z0-9_-]{1,160}$/.test(id)) {
    throw new HttpsError("invalid-argument", "Choose a valid design.");
  }
  const db = admin.firestore();
  await db.runTransaction(async (tx) => {
    const ref = db.collection(source).doc(id);
    const draft = await tx.get(ref);
    if (!draft.exists) throw new HttpsError("not-found", "Design not found.");
    const data = draft.data()!;
    if (!canDeleteDesignerListing(data, uid)) {
      throw new HttpsError("permission-denied", "Only the owner can delete this design.");
    }
    if (data.status === "deleted") return;
    const publicationId = String(data.publishedProductId || `draft_${source}_${id}`);
    if (publicationId.includes("/")) throw new HttpsError("failed-precondition", "Invalid publication link.");
    const publicationRef = db.collection("inspiration_gallery").doc(publicationId);
    const publication = await tx.get(publicationRef);
    const published = publication.data();
    if (published && (designerListingOwner(published) !== uid ||
      published.sourceDraftId !== id || published.sourceDraftCollection !== source)) {
      throw new HttpsError("failed-precondition", "Publication ownership could not be verified.");
    }
    const linkedId = String(published?.productId || "");
    if (linkedId.includes("/")) throw new HttpsError("failed-precondition", "Invalid product link.");
    const linkedRef = linkedId ? db.collection("products").doc(linkedId) : null;
    const linked = linkedRef ? await tx.get(linkedRef) : null;
    if (linked?.exists && (designerListingOwner(linked.data()!) !== uid ||
      linked.data()!.sourceDraftId !== id)) {
      throw new HttpsError("failed-precondition", "Linked product needs Admin review before removal.");
    }
    const patch = {status: "deleted", deletedByUid: uid,
      deletedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp()};
    tx.update(ref, patch);
    if (publication.exists || linked?.exists) {
      tx.set(db.doc("catalog_state/current"), {updatedAt: admin.firestore.FieldValue.serverTimestamp()});
    }
    if (publication.exists) {
      tx.update(publicationRef, patch);
      tx.delete(db.collection("inspiration_feed").doc(`gallery_${publicationId}`));
    }
    if (linked?.exists && linkedRef) {
      tx.update(linkedRef, {...patch, active: false});
      tx.delete(db.collection("inspiration_feed").doc(`product_${linkedId}`));
    }
    // Keep media referenced by purchase history and saved designs. Deletion is
    // withdrawal from discovery, not destruction of a customer's purchase.
  });
}

export const deleteDesignerListing = onCall({enforceAppCheck: true}, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in to delete a design.");
  await deleteDesignerListingForOwner(request.auth.uid,
    String(request.data?.sourceCollection ?? "product_drafts"), String(request.data?.documentId ?? ""));
  return {deleted: true};
});
