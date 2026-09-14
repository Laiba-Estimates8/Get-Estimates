"use strict";
const assert = require("node:assert/strict");
const {execFileSync} = require("node:child_process");
const path = require("node:path");
const admin = require("../functions/node_modules/firebase-admin");
if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error("Emulator required");
admin.initializeApp({projectId: "demo-get-estimates"});
const {syncDesignerPublicProfile} = require("../functions/lib/designer_public_projection");
const {mirrorPublicProfile} = require("../functions/lib/fabricator_public_projection");
const db = admin.firestore();

async function main() {
  const uid = "qa-projection-designer";
  const user = db.collection("users").doc(uid);
  const profile = db.collection("architect_public_profiles").doc(uid);
  await user.set({role: "architect", accountStatus: "approved", photoUrl: "new-photo",
    architectWorkspace: {profileName: "Designer", profileComplete: true, profilePhotoUrl: "old-photo", projects: [{title: "Published project"}]}});
  await db.collection("architect_verification").doc(uid).set({status: "approved"});
  await profile.set({phone: "private", profilePhotoUrl: "old-photo"});
  let proposed;
  await syncDesignerPublicProfile(uid, {dryRun: true, onProjection: (_, next) => {proposed = next;}});
  assert.equal(proposed.profilePhotoUrl, "new-photo");
  assert.equal((await profile.get()).data().profilePhotoUrl, "old-photo");
  await syncDesignerPublicProfile(uid);
  assert.equal((await profile.get()).data().profilePhotoUrl, "new-photo");
  assert.equal((await profile.get()).data().phone, undefined);
  assert.equal((await profile.get()).data().projects.length, 1);
  await user.update({photoUrl: "", profileImageUrl: ""});
  await syncDesignerPublicProfile(uid);
  assert.equal((await profile.get()).data().profilePhotoUrl, "");
  await user.update({accountStatus: "suspended"});
  await syncDesignerPublicProfile(uid);
  assert.equal((await profile.get()).data().verificationStatus, "restricted");
  console.log("PASS compiled Designer projection: canonical avatar, removal, privacy, content and restriction");

  const fid = "qa-projection-fabricator";
  await db.collection("users").doc(fid).set({role: "fabricator", accountStatus: "approved", photoUrl: "", profileImageUrl: ""});
  await db.collection("fabricators_verification").doc(fid).set({status: "approved"});
  await db.collection("fabricators").doc(fid).set({slug: "keep-this-slug", photoUrl: "old-photo", profileImageUrl: "old-photo"});
  await mirrorPublicProfile(fid);
  const fabricator = (await db.collection("fabricators").doc(fid).get()).data();
  assert.equal(fabricator.photoUrl, undefined);
  assert.equal(fabricator.slug, "keep-this-slug");
  assert.equal(fabricator.publicProfileEnabled, true);
  await db.doc(`users/${fid}`).update({verificationStatus: 'approved'});
  await db.doc(`fabricators_verification/${fid}`).delete();
  await mirrorPublicProfile(fid);
  assert.equal((await db.doc(`fabricators/${fid}`).get()).data().publicProfileEnabled, false);
  await db.doc(`users/${uid}`).update({accountStatus: 'approved', verificationStatus: 'approved'});
  await db.doc(`architect_verification/${uid}`).delete();
  await syncDesignerPublicProfile(uid);
  assert.equal((await profile.get()).data().verificationStatus, 'pending');
  await db.doc(`architect_verification/${uid}`).set({status: 'approved'});
  await db.doc(`users/${uid}`).update({role: 'homeowner'});
  await syncDesignerPublicProfile(uid);
  assert.equal((await profile.get()).data().verificationStatus, 'restricted');
  console.log("PASS compiled Fabricator projection: avatar removal and URL identity");

  await db.collection("users").doc("qa-legacy-designer").set({role: "architect", architectWorkspace: {profileName: "Legacy identity"}});
  const before = (await profile.get()).data();
  const output = execFileSync(process.execPath, [path.join(__dirname, "../functions/tools/backfill-professional-profiles.js"),
    "--project", "demo-get-estimates"], {encoding: "utf8", env: process.env});
  assert.match(output, /"changedFields"/);
  assert.match(output, /"mode":"dry-run"/);
  assert.deepEqual((await profile.get()).data(), before);
  assert.equal((await db.collection("architect_public_profiles").doc("qa-legacy-designer").get()).exists, false);
  console.log("PASS actual migration dry run computes changes and does not write");
  await admin.app().delete();
}
main().catch((error) => {console.error(error); process.exitCode = 1;});
