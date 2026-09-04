"use strict";
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const {initializeTestEnvironment, assertFails, assertSucceeds} = require("@firebase/rules-unit-testing");
const {doc, setDoc, updateDoc, deleteDoc, writeBatch, serverTimestamp, runTransaction} = require("firebase/firestore");
const {ref, uploadBytes, deleteObject} = require("firebase/storage");
const admin = require("../functions/node_modules/firebase-admin");
const {cleanupKycUpload, claimKycUpload, sweepKycUploads, KYC_LEASE_MS} = require("../functions/lib/designer_kyc_upload_cleanup");
if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_STORAGE_EMULATOR_HOST) throw new Error("Emulators required");
const ROOT = path.resolve(__dirname, "../../..");
const projectId = "demo-get-estimates";
admin.initializeApp({projectId, storageBucket: `${projectId}.appspot.com`});
const db = admin.firestore();
const bucket = admin.storage().bucket();
const collection = "designer_kyc_upload_leases";

async function main() {
  const env = await initializeTestEnvironment({projectId,
    firestore: {rules: fs.readFileSync(path.join(ROOT, "firestore.rules"), "utf8")},
    storage: {rules: fs.readFileSync(path.join(ROOT, "storage.rules"), "utf8")}});
  try {
    const uid = "qa-kyc-owner";
    const owner = env.authenticatedContext(uid);
    const client = owner.firestore();
    const other = env.authenticatedContext("qa-kyc-other");
    await db.doc(`users/${uid}`).set({role: "architect", roles: ["architect"]});
    let serial = 0;
    function makeLease() {
      const id = `kyctest${String(++serial).padStart(13, "0")}`;
      const storagePath = `architects/credentials_leased/${uid}/${id}/document`;
      return {id, storagePath, reference: doc(client, collection, id),
        data: {schemaVersion: 1, ownerUid: uid, storagePath, state: "pending", createdAt: serverTimestamp()}};
    }
    const upload = (l, context = owner, metadata = {}) => uploadBytes(ref(context.storage(`gs://${bucket.name}`), l.storagePath),
      new Uint8Array([1, 2, 3]), {contentType: "application/pdf", customMetadata: {
        ownerUid: uid, kycLeaseId: l.id, kycLeaseVersion: "1", ...metadata}});
    const evidence = (l, revision = 1) => ({uid, status: "pending", verificationStatus: "pending",
      accountStatus: "verification_pending", submissionRevision: revision,
      credentialStoragePath: l.storagePath, credentialUploadLeaseId: l.id});
    const attach = (l, revision = 1) => {
      const batch = writeBatch(client);
      batch.set(doc(client, "architect_verification", uid), evidence(l, revision));
      batch.update(l.reference, {state: "attached", attachedAt: serverTimestamp(), submissionRevision: revision});
      return batch.commit();
    };
    const orphan = makeLease();
    await assertFails(upload(orphan));
    await assertFails(setDoc(doc(other.firestore(), collection, orphan.id), orphan.data));
    await assertSucceeds(setDoc(orphan.reference, orphan.data));
    await assertFails(updateDoc(orphan.reference, {createdAt: serverTimestamp()}));
    await assertFails(upload(orphan, other));
    await assertFails(upload(orphan, owner, {kycLeaseId: "wrong"}));
    await assertSucceeds(upload(orphan));
    assert.equal((await bucket.file(orphan.storagePath).exists())[0], true);
    await assertFails(upload(orphan));
    await assertFails(deleteObject(ref(owner.storage(`gs://${bucket.name}`), orphan.storagePath)));
    await assertFails(deleteDoc(orphan.reference));
    await assertFails(setDoc(doc(client, "architect_verification", uid), evidence(orphan)));
    await assertFails(updateDoc(orphan.reference, {state: "attached", attachedAt: serverTimestamp(), submissionRevision: 1}));
    await assertFails(setDoc(doc(client, "architect_verification", uid), {
      ...evidence(orphan), credentialUploadLeaseId: ""}));
    await assertFails(setDoc(doc(client, "architect_verification", uid), {
      ...evidence(orphan), credentialUploadLeaseId: "",
      credentialStoragePath: `gs://${bucket.name}/${orphan.storagePath}`}));
    const future = Date.now() + 2 * KYC_LEASE_MS;
    await cleanupKycUpload(db, bucket, orphan.id, future);
    assert.equal((await bucket.file(orphan.storagePath).exists())[0], false);
    await assertFails(attach(orphan));
    await assertFails(upload(orphan));
    console.log("PASS durable lease required; immutable owner-scoped upload; cleanup-first denies attach/re-upload");

    const attached = makeLease();
    await setDoc(attached.reference, attached.data); await upload(attached);
    const forged = makeLease(); await setDoc(forged.reference, forged.data);
    const forgedBatch = writeBatch(client);
    forgedBatch.set(doc(client, "architect_verification", uid), evidence(attached));
    for (const l of [attached, forged]) forgedBatch.update(l.reference,
      {state: "attached", attachedAt: serverTimestamp(), submissionRevision: 1});
    await assertFails(forgedBatch.commit());
    assert.equal((await db.doc(`${collection}/${forged.id}`).get()).data().state, "pending");
    await assertSucceeds(attach(attached));
    await cleanupKycUpload(db, bucket, attached.id, future);
    assert.equal((await bucket.file(attached.storagePath).exists())[0], true);
    await db.doc(`architect_verification/${uid}`).update({status: "rejected"});
    const replacement = makeLease();
    await setDoc(replacement.reference, replacement.data); await upload(replacement);
    await assertSucceeds(attach(replacement, 2));
    await db.doc("users/qa-kyc-reviewer").set({role: "admin"});
    await assertSucceeds(updateDoc(doc(env.authenticatedContext("qa-kyc-reviewer").firestore(),
      "architect_verification", uid), {status: "approved", reviewedSubmissionRevision: 2,
      reviewedCredentialStoragePath: replacement.storagePath}));
    await cleanupKycUpload(db, bucket, attached.id, future);
    assert.equal((await bucket.file(attached.storagePath).exists())[0], true);
    console.log("PASS attach-first and superseded reviewed evidence remain permanently attached");

    const expired = makeLease(); await setDoc(expired.reference, expired.data);
    await db.doc(`${collection}/${expired.id}`).update({createdAt: admin.firestore.Timestamp.fromMillis(Date.now() - 2 * KYC_LEASE_MS)});
    await assertFails(upload(expired));
    await db.doc(`architect_verification/${uid}`).delete();
    await assertFails(attach(expired));
    console.log("PASS expiry blocks upload/attach before scheduler runs; getAfter rejects extra forged attachment; Office review still works");

    await db.doc(`architect_verification/${uid}`).delete();
    const legacyPath = `architects/credentials/${uid}/old-client.pdf`;
    await assertSucceeds(uploadBytes(ref(owner.storage(`gs://${bucket.name}`), legacyPath), new Uint8Array([1]), {contentType: "application/pdf"}));
    const legacyPayload = {uid, status: "pending", verificationStatus: "pending",
      accountStatus: "verification_pending", submissionRevision: 1, credentialStoragePath: legacyPath};
    await assertSucceeds(setDoc(doc(client, "architect_verification", uid), legacyPayload));
    await sweepKycUploads(db, bucket, future + KYC_LEASE_MS);
    assert.equal((await bucket.file(legacyPath).exists())[0], true);
    console.log("PASS old-client upload and submit remain accepted; scheduler never touches legacy objects");

    // Simulate a resumable upload that finishes after the first cleanup/404.
    await bucket.file(orphan.storagePath).save(Buffer.from([1]), {metadata: {metadata: {
      ownerUid: uid, kycLeaseId: orphan.id, kycLeaseVersion: "1"}}});
    await cleanupKycUpload(db, bucket, orphan.id, future + 3 * KYC_LEASE_MS);
    assert.equal((await bucket.file(orphan.storagePath).exists())[0], false);
    const crash = makeLease();
    await setDoc(crash.reference, crash.data); await upload(crash);
    assert.ok(await claimKycUpload(db, crash.id, future, "crashed-worker"));
    assert.equal(await cleanupKycUpload(db, bucket, crash.id, future), "skipped");
    assert.equal(await cleanupKycUpload(db, bucket, crash.id, future + KYC_LEASE_MS), "cleaned");
    console.log("PASS tombstones catch late uploads; crashed claim resumes safely");

    const mismatch = makeLease(); await setDoc(mismatch.reference, mismatch.data);
    await bucket.file(mismatch.storagePath).save(Buffer.from([1]));
    assert.equal(await cleanupKycUpload(db, bucket, mismatch.id, future), "retained");
    assert.equal((await bucket.file(mismatch.storagePath).exists())[0], true);

    // Compete actual Firestore transactions. Client writes still see a fresh
    // lease; only the scheduler clock is advanced to make the race testable.
    await db.doc(`architect_verification/${uid}`).delete();
    const race = makeLease(); await setDoc(race.reference, race.data); await upload(race);
    const submission = runTransaction(client, async (tx) => {
      const snapshot = await tx.get(race.reference);
      if (snapshot.data().state !== "pending") throw new Error("cleanup won");
      tx.set(doc(client, "architect_verification", uid), evidence(race));
      tx.update(race.reference, {state: "attached", attachedAt: serverTimestamp(), submissionRevision: 1});
    });
    const outcomes = await Promise.allSettled([submission, cleanupKycUpload(db, bucket, race.id, future)]);
    const state = (await db.doc(`${collection}/${race.id}`).get()).data().state;
    assert.ok(["attached", "deleting"].includes(state));
    assert.equal((await bucket.file(race.storagePath).exists())[0], state === "attached");
    assert.equal(outcomes[0].status, state === "attached" ? "fulfilled" : "rejected");
    console.log("PASS metadata mismatch retained; concurrent submit/cleanup has exactly one winner");
  } finally {await env.cleanup(); await admin.app().delete();}
}
main().catch((error) => {console.error(error); process.exitCode = 1;});
