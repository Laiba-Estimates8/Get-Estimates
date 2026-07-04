#!/usr/bin/env node
/**
 * Debug helper: find attendance docs for a user.
 *
 * Prerequisites:
 *   export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccount.json"
 *
 * Usage:
 *   node functions/tools/debug-attendance-user.js --uid <UID>
 *   node functions/tools/debug-attendance-user.js --employeeId <EMPLOYEE_ID>
 */

"use strict";

const admin = require("firebase-admin");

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

function getArg(flag) {
  const i = process.argv.indexOf(flag);
  if (i < 0) return null;
  return (process.argv[i + 1] || "").trim();
}

async function queryByUserId(db, userId) {
  const snap = await db.collection("attendance").where("userId", "==", userId).get();
  return snap.docs.map((d) => ({ id: d.id, ...d.data() }));
}

async function queryByEmployeeIdHeuristic(db, employeeId) {
  // Some legacy docs might have userId = employeeId or store employeeId separately.
  const byUserId = await db.collection("attendance").where("userId", "==", employeeId).get();
  const byEmp = await db.collection("attendance").where("employeeId", "==", employeeId).get();
  const merge = new Map();
  for (const d of [...byUserId.docs, ...byEmp.docs]) {
    merge.set(d.id, { id: d.id, ...d.data() });
  }
  return [...merge.values()];
}

function summarize(docs) {
  const sample = docs
    .slice(0, 5)
    .map((d) => ({
      id: d.id,
      userId: d.userId,
      employeeId: d.employeeId,
      checkIn: d.checkIn?.toDate?.() || d.checkIn,
      status: d.status,
    }));
  return { count: docs.length, sample };
}

async function main() {
  const uid = getArg("--uid");
  const employeeId = getArg("--employeeId");
  if (!uid && !employeeId) {
    console.error("Pass --uid <UID> or --employeeId <EMPLOYEE_ID>");
    process.exit(1);
  }

  const db = initAdmin();

  if (uid) {
    const docs = await queryByUserId(db, uid);
    console.log(JSON.stringify({ query: { userId: uid }, ...summarize(docs) }, null, 2));
  }

  if (employeeId) {
    const docs = await queryByEmployeeIdHeuristic(db, employeeId);
    console.log(
      JSON.stringify({ query: { employeeId }, ...summarize(docs) }, null, 2),
    );
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});

