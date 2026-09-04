"use strict";
const admin = require("firebase-admin");
const {createHash} = require("node:crypto");
const execute = process.argv.includes("--execute");
const projectIndex = process.argv.indexOf("--project");
const projectId = projectIndex < 0 ? "get-estimates-pk" : process.argv[projectIndex + 1];
if (!projectId) throw new Error("A project ID is required.");
admin.initializeApp({projectId, storageBucket: projectId + ".firebasestorage.app"});
const db = admin.firestore();
const hash = (id) => createHash("sha256").update(id).digest("hex").slice(0, 12);
async function scan(collection, consume) {
  let cursor;
  while (true) {
    let query = db.collection(collection).orderBy(admin.firestore.FieldPath.documentId()).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) break;
    for (const doc of page.docs) await consume(doc);
    cursor = page.docs.at(-1);
  }
}
async function main() {
  const totals = {designerProducts: 0, linked: 0, recoverable: 0, recovered: 0,
    ambiguous: 0, paymentRequests: 0, invalidProof: 0, subscriptions: 0, trialAnchorMismatch: 0};
  await scan("inspiration_gallery", async (product) => {
    const data = product.data();
    if (data.type !== "architect_design" || data.ownerRole !== "architect" || data.role !== "architect") return;
    totals.designerProducts++;
    const uid = typeof data.uid === "string" ? data.uid : "";
    if (!uid || data.status !== "active" || !(await db.collection("users").doc(uid).get()).exists) {
      totals.ambiguous++; return;
    }
    const linked = await db.collection("product_drafts").where("publishedProductId", "==", product.id).limit(2).get();
    const legacy = await db.collection("drafts").where("publishedProductId", "==", product.id).limit(2).get();
    const existing = [...linked.docs, ...legacy.docs];
    if (existing.length) {
      if (existing.length === 1 && existing[0].data().uid === uid) totals.linked++;
      else totals.ambiguous++;
      return;
    }
    const collection = data.sourceDraftCollection === "drafts" ? "drafts" : "product_drafts";
    const id = data.sourceDraftId || "restored_" + product.id;
    if (typeof id !== "string" || id.includes("/")) {totals.ambiguous++; return;}
    const ref = db.collection(collection).doc(id);
    if ((await ref.get()).exists) {totals.ambiguous++; return;}
    totals.recoverable++;
    console.log(JSON.stringify({kind: "owner_link", productHash: hash(product.id), mode: execute ? "execute" : "dry-run"}));
    if (!execute) return;
    await db.runTransaction(async (transaction) => {
      const [current, draft, owner] = await transaction.getAll(product.ref, ref, db.collection("users").doc(uid));
      const value = current.data();
      if (!owner.exists || draft.exists || value?.uid !== uid || value?.status !== "active" ||
          value?.type !== "architect_design" || value?.ownerRole !== "architect" || value?.role !== "architect") {
        throw new Error("Publication changed during recovery; rerun the dry run.");
      }
      transaction.create(ref, {...value, status: "approved", publishedProductId: product.id,
        source: "historical_owner_link_recovery", recoveredAt: admin.firestore.FieldValue.serverTimestamp()});
      transaction.update(product.ref, {sourceDraftId: id, sourceDraftCollection: collection});
    });
    totals.recovered++;
  });
  await scan("fabricator_subscription_payment_requests", async (doc) => {
    totals.paymentRequests++;
    const data = doc.data(), uid = String(data.ownerUid || data.fabricatorId || "");
    const operation = String(data.clientOperationId || ""), path = String(data.paymentProofImagePath || "");
    let valid = !!uid && !!operation && path.startsWith("fabricators/subscriptions/payment_proofs/" + uid + "/" + operation + "/");
    if (valid) {
      try {
        const [metadata] = await admin.storage().bucket().file(path).getMetadata();
        valid = metadata.metadata?.ownerUid === uid && metadata.metadata?.clientOperationId === operation &&
          String(metadata.contentType).startsWith("image/") && Number(metadata.size) > 0 &&
          Number(metadata.size) <= 10 * 1024 * 1024;
      } catch (_) {valid = false;}
    }
    if (!valid) {
      totals.invalidProof++;
      console.log(JSON.stringify({kind: "manual_payment_review", idHash: hash(doc.id)}));
    }
  });
  await scan("fabricator_subscriptions", async (doc) => {
    totals.subscriptions++;
    const data = doc.data();
    if (!data.trialAnchorAt) return;
    let valid = false;
    try {
      const auth = await admin.auth().getUser(doc.id);
      valid = Math.abs(data.trialAnchorAt.toMillis() - Date.parse(auth.metadata.creationTime)) < 1000;
    } catch (_) {}
    if (!valid) {
      totals.trialAnchorMismatch++;
      console.log(JSON.stringify({kind: "manual_trial_review", idHash: hash(doc.id)}));
    }
  });
  console.log(JSON.stringify({projectId, mode: execute ? "executed" : "dry-run", totals}));
  await admin.app().delete();
}
main().catch((error) => {console.error(error.message); process.exitCode = 1;});
