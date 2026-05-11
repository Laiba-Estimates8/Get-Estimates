#!/usr/bin/env node
/**
 * Deletes Office Suite staff accounts only (email ends with @crm.pk).
 * Does not touch homeowner / fabricator / other users in `users/` (e.g. @getestimates.app).
 *
 * Prerequisites (same as other tools in this folder):
 *   export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccount.json"
 *   or use Firebase / gcloud ADC with access to project get-estimates-pk.
 *
 * Usage (from functions/):
 *   node tools/delete-office-suite-users.js --dry-run
 *   node tools/delete-office-suite-users.js --execute
 *
 * Firebase UID in firestore.rules as isProjectAdminUid — never deleted.
 */

"use strict";

const admin = require("firebase-admin");

/** From firestore.rules `isProjectAdminUid` — do not delete this Auth user / users doc. */
const SKIP_UIDS = new Set(["s2agUHKHhqgYRK8RVCRP60Axqvk2"]);

const CRM_SUFFIX = "@crm.pk";

function isCrmPkEmail(email) {
  const e = (email || "").toString().trim().toLowerCase();
  return e.endsWith(CRM_SUFFIX);
}

const dryRun = process.argv.includes("--dry-run");
const execute = process.argv.includes("--execute");

function initAdmin() {
  if (!admin.apps.length) {
    const projectId =
      process.env.GCLOUD_PROJECT ||
      process.env.GOOGLE_CLOUD_PROJECT ||
      "get-estimates-pk";
    admin.initializeApp({ projectId });
  }
  return { auth: admin.auth(), db: admin.firestore() };
}

/** @returns {Promise<string[]>} */
async function listCrmPkAuthUids(auth) {
  const uids = [];
  let nextPageToken;
  do {
    const res = await auth.listUsers(1000, nextPageToken);
    for (const u of res.users) {
      if (!isCrmPkEmail(u.email)) continue;
      if (SKIP_UIDS.has(u.uid)) {
        console.log(`[skip] Auth ${u.uid} (project-admin UID)`);
        continue;
      }
      uids.push(u.uid);
    }
    nextPageToken = res.pageToken;
  } while (nextPageToken);
  return uids;
}

/** @returns {Promise<string[]>} */
async function listCrmPkFirestoreDocIds(db) {
  const ids = [];
  let lastDoc = null;
  const page = 500;
  for (;;) {
    let q = db
      .collection("users")
      .orderBy(admin.firestore.FieldPath.documentId())
      .limit(page);
    if (lastDoc) q = q.startAfter(lastDoc);
    const snap = await q.get();
    if (snap.empty) break;
    for (const doc of snap.docs) {
      const email = doc.get("email");
      if (!isCrmPkEmail(email)) continue;
      if (SKIP_UIDS.has(doc.id)) {
        console.log(`[skip] Firestore users/${doc.id} (project-admin UID)`);
        continue;
      }
      ids.push(doc.id);
    }
    lastDoc = snap.docs[snap.docs.length - 1];
    if (snap.size < page) break;
  }
  return ids;
}

async function main() {
  if ((dryRun && execute) || (!dryRun && !execute)) {
    console.error("Specify exactly one of: --dry-run   or   --execute");
    process.exit(1);
  }

  const { auth, db } = initAdmin();
  const authUids = await listCrmPkAuthUids(auth);
  const firestoreIds = await listCrmPkFirestoreDocIds(db);
  const union = [...new Set([...authUids, ...firestoreIds])];

  console.log(`Auth users (@crm.pk): ${authUids.length}`);
  console.log(`Firestore users/* (@crm.pk email): ${firestoreIds.length}`);
  console.log(`Unique UIDs to remove (Auth +/or Firestore): ${union.length}`);

  if (union.length && union.length <= 30) {
    console.log("UIDs:", union.join(", "));
  }

  if (dryRun) {
    console.log("Dry run complete — no deletions.");
    return;
  }

  let authOk = 0;
  let authSkip = 0;
  let fsOk = 0;
  for (const uid of union) {
    try {
      await auth.deleteUser(uid);
      authOk++;
    } catch (e) {
      if (e.code === "auth/user-not-found") authSkip++;
      else console.warn(`Auth delete failed ${uid}:`, e.message || e);
    }
    try {
      await db.collection("users").doc(uid).delete();
      fsOk++;
    } catch (e) {
      console.warn(`Firestore delete failed users/${uid}:`, e.message || e);
    }
  }

  console.log(
    `Done. Auth deleted: ${authOk}, Auth already-missing: ${authSkip}, Firestore deletes attempted: ${fsOk}`,
  );
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
