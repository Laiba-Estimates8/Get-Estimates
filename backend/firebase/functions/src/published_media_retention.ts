import * as admin from "firebase-admin";

// Conservatively retain these roots when an owner has published products. Older
// publications may still reference portfolio/project assets rather than designs.
export const PUBLISHED_MEDIA_ROOTS = [
  "architect_designs", "architect_portfolio", "architect_projects",
] as const;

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
      status: "manual_review", policy: "retain_all_published_media",
      preservedStoragePrefixes: PUBLISHED_MEDIA_ROOTS.map((root) => `${root}/${uid}/`),
      lastInventoryAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
    for (const product of page.docs) {
      // Keep the canonical record unchanged, including purchaser references.
      batch.set(hold.collection("products").doc(product.id), {
        productPath: product.ref.path,
        snapshot: product.data(),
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
