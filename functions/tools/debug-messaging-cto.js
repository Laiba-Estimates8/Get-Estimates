#!/usr/bin/env node
/**
 * Audit Office Suite messaging prerequisites for a user.
 *
 *   node functions/tools/debug-messaging-cto.js --email cto@getestimates.pk
 *   node functions/tools/debug-messaging-cto.js --uid <AUTH_UID>
 */

"use strict";

const admin = require("firebase-admin");

function initAdmin() {
  if (!admin.apps.length) {
    admin.initializeApp({
      projectId:
        process.env.GCLOUD_PROJECT ||
        process.env.GOOGLE_CLOUD_PROJECT ||
        "get-estimates-pk",
    });
  }
  return admin.firestore();
}

function getArg(flag) {
  const i = process.argv.indexOf(flag);
  if (i < 0) return null;
  return (process.argv[i + 1] || "").trim();
}

const OFFICE_ROLES = new Set([
  "superadmin",
  "cto",
  "operationsmanager",
  "admin",
  "mag",
  "magmanager",
  "salesmanager",
  "fse",
  "qc",
  "vettingofficer",
  "cx",
  "hr",
  "financeaccounts",
]);

function threadKey(a, b) {
  const ordered = [a, b].sort();
  return `${ordered[0]}_${ordered[1]}`;
}

async function findUserByEmail(db, email) {
  const snap = await db
    .collection("users")
    .where("email", "==", email)
    .limit(3)
    .get();
  return snap.docs;
}

async function main() {
  const db = initAdmin();
  const email = getArg("--email");
  const uid = getArg("--uid");

  let userDoc = null;
  if (uid) {
    const d = await db.collection("users").doc(uid).get();
    if (d.exists) userDoc = d;
  } else if (email) {
    const docs = await findUserByEmail(db, email.toLowerCase());
    if (docs.length) userDoc = docs[0];
  } else {
    const docs = await db
      .collection("users")
      .where("role", "in", ["cto", "superadmin"])
      .limit(5)
      .get();
    console.log("No --email/--uid; sample superadmin/cto profiles:\n");
    for (const d of docs.docs) {
      const data = d.data();
      console.log(`  ${d.id}  role=${data.role}  email=${data.email}`);
    }
    return;
  }

  if (!userDoc) {
    console.error("User not found.");
    process.exit(1);
  }

  const data = userDoc.data();
  const myUid = userDoc.id;
  const role = (data.role || "").toString();
  const roleOk = OFFICE_ROLES.has(role.toLowerCase());

  console.log("=== Caller profile ===");
  console.log("uid:", myUid);
  console.log("email:", data.email);
  console.log("role:", role, roleOk ? "(office OK)" : "(NOT office role)");
  console.log("roles[]:", data.roles);

  const peerEmail = getArg("--peerEmail") || "tahoorzia@getestimates.pk";
  const peerDocs = await findUserByEmail(db, peerEmail.toLowerCase());
  if (!peerDocs.length) {
    console.log("\nPeer not found:", peerEmail);
    return;
  }
  const peer = peerDocs[0];
  const peerData = peer.data();
  const key = threadKey(myUid, peer.id);

  console.log("\n=== Peer ===");
  console.log("uid:", peer.id);
  console.log("email:", peerData.email);
  console.log("role:", peerData.role);

  console.log("\n=== Thread paths ===");
  const deterministicRef = db.collection("chat_threads").doc(key);
  const det = await deterministicRef.get();
  console.log(`chat_threads/${key}`);
  console.log("  exists:", det.exists);
  if (det.exists) {
    console.log("  participants:", det.data().participants);
  }

  const legacy = await db
    .collection("chat_threads")
    .where("participants", "array-contains", myUid)
    .where("threadKey", "==", key)
    .limit(3)
    .get();
  console.log("\nLegacy query (participants + threadKey):", legacy.size, "doc(s)");
  for (const d of legacy.docs) {
    console.log(" ", d.id, d.data().participants);
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
