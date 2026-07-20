#!/usr/bin/env node
/**
 * Normalizes shared user role fields before deploying compact Firebase rules.
 *
 * Usage from backend/firebase/functions:
 *   node tools/migrate-user-role-normalization.js --dry-run
 *   node tools/migrate-user-role-normalization.js --execute
 */

"use strict";

const admin = require("firebase-admin");

const ROLE_ALIASES = Object.freeze({
  superadmin: "superadmin",
  super_admin: "super_admin",
  socialreporter: "socialreporter",
  social_reporter: "social_reporter",
  "social reporter": "social_reporter",
  "social-reporter": "social_reporter",
  homeowner: "homeowner",
  "home owner": "homeowner",
  magmanager: "magmanager",
});

function canonicalRole(value) {
  const normalized = String(value ?? "").trim().toLowerCase();
  if (!normalized) return "";
  const compact = normalized.replace(/[^a-z0-9_ -]/g, "");
  return ROLE_ALIASES[compact] || compact.replace(/[ -]+/g, "");
}

function initAdmin() {
  if (!admin.apps.length) {
    const projectId = process.env.GCLOUD_PROJECT ||
      process.env.GOOGLE_CLOUD_PROJECT ||
      "get-estimates-pk";
    admin.initializeApp({projectId});
  }
  return admin.firestore();
}

async function main() {
  const dryRun = process.argv.includes("--dry-run");
  const execute = process.argv.includes("--execute");
  if (dryRun === execute) {
    throw new Error("Specify exactly one of --dry-run or --execute.");
  }

  const db = initAdmin();
  const users = await db.collection("users").get();
  let changed = 0;
  let unchanged = 0;
  let batch = db.batch();
  let batchSize = 0;

  for (const user of users.docs) {
    const data = user.data() || {};
    const primary = canonicalRole(data.role);
    const sourceRoles = Array.isArray(data.roles) ? data.roles : [];
    const roles = [...new Set([
      ...sourceRoles.map(canonicalRole),
      primary,
    ].filter(Boolean))];
    const currentRoles = sourceRoles.map((role) => String(role).trim());
    const rolesChanged = JSON.stringify(roles) !== JSON.stringify(currentRoles);
    const primaryChanged = primary && primary !== String(data.role ?? "").trim();
    if (!rolesChanged && !primaryChanged) {
      unchanged += 1;
      continue;
    }

    changed += 1;
    console.log(JSON.stringify({
      uid: user.id,
      role: primary || null,
      roles,
    }));
    if (!execute) continue;

    const patch = {
      roles,
      roleNormalizationVersion: 1,
      roleNormalizedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (primary) patch.role = primary;
    batch.set(user.ref, patch, {merge: true});
    batchSize += 1;
    if (batchSize == 400) {
      await batch.commit();
      batch = db.batch();
      batchSize = 0;
    }
  }

  if (execute && batchSize > 0) await batch.commit();
  console.log(JSON.stringify({
    mode: execute ? "execute" : "dry-run",
    scanned: users.size,
    changed,
    unchanged,
  }, null, 2));
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : String(error));
  process.exitCode = 1;
});
