"use strict";
const assert = require("node:assert/strict");
const admin = require("../functions/node_modules/firebase-admin");
if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_STORAGE_EMULATOR_HOST) throw new Error("Emulators required");
admin.initializeApp({projectId: "demo-get-estimates", storageBucket: "demo-get-estimates.appspot.com"});
const db = admin.firestore();
const auth = admin.auth();
auth.getUser = async (uid) => ({uid, metadata: {creationTime: "2020-01-01T00:00:00.000Z"}});
auth.deleteUser = async () => {};
const {ensureFabricatorSubscriptionRecord, reviewFabricatorSubscriptionPaymentRequest} = require("../functions/lib/fabricator_subscription");
const {cleanupScheduledAccountDeletions} = require("../functions/lib/account_deletion");
const {syncDesignerPublicProfile} = require("../functions/lib/designer_public_projection");

async function main() {
  const uid = "qa-trial-integrity";
  await db.collection("users").doc(uid).set({role: "fabricator", roles: ["fabricator"], verificationStatus: "approved",
    createdAt: admin.firestore.Timestamp.fromDate(new Date("2090-01-01"))});
  await ensureFabricatorSubscriptionRecord.run({auth: {uid}, data: {}});
  const subscription = (await db.collection("fabricator_subscriptions").doc(uid).get()).data();
  assert.equal(subscription.trialStartedAt.toDate().getUTCFullYear(), 2020);
  assert.equal(subscription.trialAnchorSource, "firebase_auth.creationTime");
  console.log("PASS actual trial callable ignores client-manipulated account creation date");

  await db.collection("users").doc("qa-finance").set({role: "financeaccounts"});
  const operation = "qa-payment-operation";
  const proof = `fabricators/subscriptions/payment_proofs/${uid}/${operation}/proof.jpg`;
  const payment = db.collection("fabricator_subscription_payment_requests").doc("qa-payment-review");
  await payment.set({ownerUid: uid, fabricatorId: uid, clientOperationId: operation,
    paymentProofImagePath: proof, status: "submitted", revision: 1, billingCycleMonths: 1, planId: "silver_monthly"});
  const review = () => reviewFabricatorSubscriptionPaymentRequest.run({auth: {uid: "qa-finance"},
    data: {requestId: payment.id, decision: "approved", expectedRevision: 1}});
  await assert.rejects(review, (error) => error.code === "failed-precondition");
  assert.equal((await payment.get()).data().status, "submitted");
  await admin.storage().bucket().file(proof).save(Buffer.from([1, 2, 3]), {
    metadata: {contentType: "image/jpeg", metadata: {ownerUid: uid, clientOperationId: operation}},
  });
  await review();
  assert.equal((await payment.get()).data().status, "approved");
  await assert.rejects(review, (error) => error.code === "aborted");
  console.log("PASS actual review callable refuses missing proof, accepts valid evidence and denies duplicate approval");

  const deleted = "qa-deleted-designer";
  await db.collection("users").doc(deleted).set({role: "architect", accountStatus: "pending_deletion",
    accountDeletionScheduledFor: admin.firestore.Timestamp.fromMillis(0)});
  for (const collection of ["architect_verification", "architect_public_profiles", "architect_subscriptions"]) {
    await db.collection(collection).doc(deleted).set({uid: deleted});
  }
  const inquiry = db.collection("architect_inquiries").doc("qa-delete-inquiry");
  await inquiry.set({architectUid: deleted, homeownerUid: "retained-homeowner"});
  await inquiry.collection("messages").doc("private").set({text: "Private history"});
  const credential = admin.storage().bucket().file(`architects/credentials/${deleted}/proof.pdf`);
  await credential.save(Buffer.from([1]), {metadata: {contentType: "application/pdf"}});
  await cleanupScheduledAccountDeletions.run({scheduleTime: new Date().toISOString()});
  assert.equal((await db.collection("users").doc(deleted).get()).exists, false);
  assert.equal((await inquiry.collection("messages").doc("private").get()).exists, false);
  assert.equal((await credential.exists())[0], false);
  for (const collection of ["architect_verification", "architect_public_profiles", "architect_subscriptions"]) {
    assert.equal((await db.collection(collection).doc(deleted).get()).exists, false);
  }
  await syncDesignerPublicProfile(deleted);
  assert.equal((await db.collection("architect_public_profiles").doc(deleted).get()).exists, false);
  console.log("PASS actual deletion job purges private Designer data/history/evidence without recreating a profile");
  await admin.app().delete();
}
main().catch((error) => {console.error(error); process.exitCode = 1;});
