#!/usr/bin/env node
/**
 * One-time migration: rename vetting category key "Safety Grill" → "Railings & Grills"
 * in Firestore (and optional display cleanup on related documents).
 *
 * Prerequisites:
 *   - Firebase Admin credentials (one of):
 *       export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccount.json"
 *     or run after `firebase login` with a user that has access (ADC), if your
 *     environment supports it for Admin SDK.
 *
 * Usage (from repo root):
 *   cd functions && node tools/migrate-railings-grills-firestore.js
 *
 * Dry run (no writes):
 *   cd functions && node tools/migrate-railings-grills-firestore.js --dry-run
 */

"use strict";

const admin = require("firebase-admin");

const LEGACY = "Safety Grill";
const CURRENT = "Railings & Grills";

const dryRun = process.argv.includes("--dry-run");

function initAdmin() {
  if (!admin.apps.length) {
    const projectId =
      process.env.GCLOUD_PROJECT ||
      process.env.GOOGLE_CLOUD_PROJECT ||
      "get-estimates-pk";
    admin.initializeApp({ projectId });
  }
  return admin.firestore();
}

function renameKeyInMap(obj, legacy, current, { sumIfBoth } = { sumIfBoth: false }) {
  if (!obj || typeof obj !== "object") return { changed: false, next: obj };
  const next = { ...obj };
  let changed = false;
  if (Object.prototype.hasOwnProperty.call(next, legacy)) {
    const v = next[legacy];
    delete next[legacy];
    if (Object.prototype.hasOwnProperty.call(next, current)) {
      if (sumIfBoth && typeof v === "number" && typeof next[current] === "number") {
        next[current] = next[current] + v;
      }
    } else {
      next[current] = v;
    }
    changed = true;
  }
  return { changed, next };
}

async function migrateVettingCharges(db) {
  const ref = db.collection("system_settings").doc("vetting_charges");
  const snap = await ref.get();
  if (!snap.exists) {
    console.log("[vetting_charges] Document missing — nothing to migrate.");
    return 0;
  }
  const data = snap.data() || {};
  const charges = data.charges || {};
  const { changed, next } = renameKeyInMap(charges, LEGACY, CURRENT, {
    sumIfBoth: false,
  });
  if (!changed) {
    console.log("[vetting_charges] charges map already uses new key (or no legacy key).");
    return 0;
  }
  if (dryRun) {
    console.log("[vetting_charges] DRY RUN would set charges to:", JSON.stringify(next));
    return 1;
  }
  await ref.set(
    {
      charges: next,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedBy: "migration:railings-grills-firestore",
    },
    { merge: true }
  );
  console.log("[vetting_charges] Updated system_settings/vetting_charges charges map.");
  return 1;
}

async function migrateVettingRequests(db) {
  const col = db.collection("vetting_requests");
  const snap = await col.get();
  let updates = 0;
  let batch = db.batch();
  let batchCount = 0;

  const flush = async () => {
    if (batchCount === 0) return;
    if (!dryRun) await batch.commit();
    batch = db.batch();
    batchCount = 0;
  };

  for (const doc of snap.docs) {
    const d = doc.data();
    let patch = {};
    const cq = renameKeyInMap(d.categoryQuantities || {}, LEGACY, CURRENT, {
      sumIfBoth: true,
    });
    const cc = renameKeyInMap(d.categoryCharges || {}, LEGACY, CURRENT, {
      sumIfBoth: false,
    });
    if (cq.changed) patch.categoryQuantities = cq.next;
    if (cc.changed) patch.categoryCharges = cc.next;
    if (Object.keys(patch).length === 0) continue;

    updates++;
    if (dryRun) {
      console.log(`[vetting_requests/${doc.id}] DRY RUN patch:`, JSON.stringify(patch));
      continue;
    }
    batch.update(doc.ref, patch);
    batchCount++;
    if (batchCount >= 450) await flush();
  }
  await flush();
  console.log(
    `[vetting_requests] ${dryRun ? "Would update" : "Updated"} ${updates} document(s) with legacy category key.`
  );
  return updates;
}

async function migrateVettingForms(db) {
  const col = db.collection("vetting_forms");
  const snap = await col.get();
  let updates = 0;
  let batch = db.batch();
  let batchCount = 0;

  const flush = async () => {
    if (batchCount === 0) return;
    if (!dryRun) await batch.commit();
    batch = db.batch();
    batchCount = 0;
  };

  for (const doc of snap.docs) {
    const d = doc.data();
    if (d.category !== LEGACY) continue;
    updates++;
    if (dryRun) {
      console.log(`[vetting_forms/${doc.id}] DRY RUN category: ${LEGACY} → ${CURRENT}`);
      continue;
    }
    batch.update(doc.ref, { category: CURRENT });
    batchCount++;
    if (batchCount >= 450) await flush();
  }
  await flush();
  console.log(
    `[vetting_forms] ${dryRun ? "Would update" : "Updated"} ${updates} document(s).`
  );
  return updates;
}

async function main() {
  initAdmin();
  const db = admin.firestore();

  console.log(
    dryRun
      ? "=== DRY RUN (no writes) ==="
      : "=== Migrating Firestore: Safety Grill → Railings & Grills ==="
  );

  await migrateVettingCharges(db);
  await migrateVettingRequests(db);
  await migrateVettingForms(db);

  console.log("Done.");
  process.exit(0);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
