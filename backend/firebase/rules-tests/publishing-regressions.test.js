"use strict";
const fs = require("node:fs");
const path = require("node:path");
const assert = require("node:assert/strict");
const {initializeTestEnvironment, assertFails} = require("@firebase/rules-unit-testing");
const firestore = require("firebase/firestore");

async function main() {
  const root = path.resolve(__dirname, "../../..");
  const env = await initializeTestEnvironment({projectId: "demo-get-estimates",
    firestore: {rules: fs.readFileSync(path.join(root, "firestore.rules"), "utf8")}});
  try {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await firestore.setDoc(firestore.doc(ctx.firestore(), "users", "qa-publisher"), {role: "admin", roles: ["admin"]});
      await firestore.setDoc(firestore.doc(ctx.firestore(), "product_drafts", "qa-publish"), {
        uid: "qa-designer", role: "architect", ownerRole: "architect", type: "architect_design",
        status: "pending", title: "Canonical design", description: "Original description",
        assetUrl: "https://example.invalid/original.jpg",
      });
      await firestore.setDoc(firestore.doc(ctx.firestore(), "drafts", "qa-legacy-publish"), {
        uid: "qa-designer", role: "architect", ownerRole: "architect", type: "architect_design",
        status: "pending", title: "Legacy canonical design", description: "Legacy original description",
        assetUrl: "https://example.invalid/legacy-original.jpg",
      });
    });
    const db = env.authenticatedContext("qa-publisher").firestore();
    // Exercise the real Admin publishing function; only taxonomy/media helpers
    // are isolated because this is a persistence/authorization regression test.
    const source = fs.readFileSync(path.join(root, "apps/admin-panel/src/firebase/services.js"), "utf8");
    const body = source.slice(source.indexOf("export async function publishProductDraft("),
      source.indexOf("export async function updateInspirationGalleryItem("))
      .replace("export async function", "async function");
    const dependencies = {
      ...firestore, db, PRODUCT_DRAFTS_COLLECTION: "product_drafts", INSPIRATION_GALLERY_COLLECTION: "inspiration_gallery",
      currentAdminActorMeta: () => ({createdBy: "Admin", createdByUid: "qa-publisher", createdByEmail: "qa@example.invalid", createdByName: "QA"}),
      normalizeDescriptionHtml: (html, text) => html || `<p>${text}</p>`,
      homeownerPromotedCategoryForRow: () => null,
      homeownerCanonicalStorageFields: () => null,
      homeownerCanonicalCategoryTag: () => null,
      withHomeownerCategoryContractTags: (tags) => tags,
      orderedDraftImageUrlsFromDoc: (row) => [row.assetUrl],
      mediaDerivativeFieldsForImageUrl: () => ({}),
    };
    const publish = new Function(...Object.keys(dependencies), `${body}\nreturn publishProductDraft;`)(...Object.values(dependencies));
    const results = await Promise.all([publish("qa-publish"), publish("qa-publish")]);
    assert.equal(results[0], results[1]);
    assert.equal(await publish("qa-publish"), results[0]);
    const products = await firestore.getDocs(firestore.query(firestore.collection(db, "inspiration_gallery"),
      firestore.where("sourceDraftId", "==", "qa-publish")));
    assert.equal(products.size, 1);
    const draft = (await firestore.getDoc(firestore.doc(db, "product_drafts", "qa-publish"))).data();
    assert.equal(draft.status, "approved");
    assert.equal(draft.publishedProductId, products.docs[0].id);
    assert.equal(products.docs[0].data().description, "Original description");
    assert.equal(products.docs[0].data().creatorUid, "qa-designer");
    assert.equal(products.docs[0].data().creatorRole, "designer");
    const legacyProductId = await publish("qa-legacy-publish", {
      sourceCollection: "drafts",
      sourceDocId: "qa-legacy-publish",
    });
    assert.equal(legacyProductId, "draft_drafts_qa-legacy-publish");
    assert.equal(await publish("qa-legacy-publish", {
      sourceCollection: "drafts",
      sourceDocId: "qa-legacy-publish",
    }), legacyProductId);
    const legacyDraft = (await firestore.getDoc(
      firestore.doc(db, "drafts", "qa-legacy-publish"),
    )).data();
    const legacyProduct = (await firestore.getDoc(
      firestore.doc(db, "inspiration_gallery", legacyProductId),
    )).data();
    assert.equal(legacyDraft.status, "approved");
    assert.equal(legacyDraft.publishedProductId, legacyProductId);
    assert.equal(legacyProduct.sourceDraftCollection, "drafts");
    assert.equal(legacyProduct.description, "Legacy original description");
    const owner = env.authenticatedContext("qa-designer").firestore();
    await assertFails(firestore.updateDoc(firestore.doc(owner, "product_drafts", "qa-publish"), {description: "Bypass review"}));
    await assertFails(firestore.deleteDoc(firestore.doc(owner, "product_drafts", "qa-publish")));
    await assertFails(firestore.updateDoc(firestore.doc(owner, "drafts", "qa-legacy-publish"), {description: "Bypass review"}));
    await assertFails(firestore.deleteDoc(firestore.doc(owner, "drafts", "qa-legacy-publish")));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await firestore.updateDoc(firestore.doc(ctx.firestore(), "product_drafts", "qa-publish"), {
        status: "deleted", deletedAt: firestore.Timestamp.now(),
      });
    });
    await assert.rejects(publish("qa-publish"), /removed this listing/);
    console.log("PASS simultaneous publish, retry idempotency, current/legacy canonical identity and published-draft immutability");
  } finally { await env.cleanup(); }
}
main().catch((error) => {console.error(error); process.exitCode = 1;});
