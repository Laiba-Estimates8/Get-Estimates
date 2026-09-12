"use strict";
const assert = require("node:assert/strict");
if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error("Firestore emulator required");
const admin = require("../functions/node_modules/firebase-admin");
admin.initializeApp({projectId: "demo-get-estimates"});
const {deleteDesignerListingForOwner} = require("../functions/lib/designer_listing_deletion");
const db = admin.firestore();
async function main() {
  for (const source of ["product_drafts", "drafts"]) {
    const id = `delete-test-${source}`;
    const publicationId = `draft_${source}_${id}`;
    const draft = db.collection(source).doc(id);
    const publication = db.collection("inspiration_gallery").doc(publicationId);
    const fields = {uid: "owner", ownerRole: "architect", type: "architect_design"};
    await draft.set({...fields, status: "approved", publishedProductId: publicationId});
    await publication.set({...fields, status: "active", sourceDraftId: id, sourceDraftCollection: source});
    await db.collection("inspiration_feed").doc(`gallery_${publicationId}`).set({status: "active"});
    await assert.rejects(deleteDesignerListingForOwner("other", source, id));
    assert.equal((await publication.get()).data().status, "active");
    await Promise.all([deleteDesignerListingForOwner("owner", source, id), deleteDesignerListingForOwner("owner", source, id)]);
    assert.equal((await draft.get()).data().status, "deleted");
    assert.equal((await publication.get()).data().status, "deleted");
    assert.equal((await db.collection("inspiration_feed").doc(`gallery_${publicationId}`).get()).exists, false);
    await draft.set({...fields, status: "rejected"});
    await publication.delete();
    await deleteDesignerListingForOwner("owner", source, id);
    assert.equal((await draft.get()).data().status, "deleted");
    await draft.set({...fields, status: "approved", publishedProductId: publicationId});
    await publication.set({...fields, uid: "another-owner", status: "active", sourceDraftId: id, sourceDraftCollection: source});
    await assert.rejects(deleteDesignerListingForOwner("owner", source, id));
    assert.equal((await draft.get()).data().status, "approved");
    await draft.delete();
    await publication.delete();
  }
  console.log("PASS owner deletion, rejected removal, legacy/current drafts, duplicate retries, feed removal, wrong-owner link rollback");
}
main().then(() => admin.app().delete()).catch((error) => { console.error(error); process.exitCode = 1; });
