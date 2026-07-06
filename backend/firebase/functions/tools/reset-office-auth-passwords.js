#!/usr/bin/env node
/**
 * Resets Firebase Auth passwords for Office Suite staff (default: 123456).
 *
 * Prerequisites:
 *   export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccount.json"
 *
 * Usage (from repo root or functions/):
 *   node functions/tools/reset-office-auth-passwords.js --dry-run
 *   node functions/tools/reset-office-auth-passwords.js --execute
 *   node functions/tools/reset-office-auth-passwords.js --execute --email tahoorzia@getestimates.pk
 */

"use strict";

const admin = require("firebase-admin");

const DEFAULT_PASSWORD = "123456";

/** UIDs reported from Firebase Console (May 2026). */
const STAFF_BY_UID = {
  "4Ui2eKAJKaU3NkIfcCk2FwyWQHW2": "s.tubabatool@getestimates.pk",
  zuh9SvMlHuMzXKqDiz6cYYPHVFN2: "tahoorzia@getestimates.pk",
  JqsSF58A50bK0FqrfJqrzJnrzgy1: "arfaatique@getestimates.pk",
  "0cgFO2cTjhV07S82f0Ky3Aw52h62": "tayibaashfaq@getestimates.pk",
};

function initAdmin() {
  if (!admin.apps.length) {
    const projectId =
      process.env.GCLOUD_PROJECT ||
      process.env.GOOGLE_CLOUD_PROJECT ||
      "get-estimates-pk";
    admin.initializeApp({ projectId });
  }
  return admin.auth();
}

async function main() {
  const dryRun = process.argv.includes("--dry-run");
  const execute = process.argv.includes("--execute");
  const emailFlag = process.argv.indexOf("--email");
  const singleEmail =
    emailFlag >= 0 ? process.argv[emailFlag + 1]?.trim().toLowerCase() : null;

  if (!dryRun && !execute) {
    console.error("Pass --dry-run or --execute");
    process.exit(1);
  }

  const auth = initAdmin();
  const password =
    process.env.OFFICE_DEFAULT_PASSWORD?.trim() || DEFAULT_PASSWORD;

  let targets = Object.entries(STAFF_BY_UID);
  if (singleEmail) {
    const user = await auth.getUserByEmail(singleEmail);
    targets = [[user.uid, singleEmail]];
  }

  for (const [uid, expectedEmail] of targets) {
    const user = await auth.getUser(uid);
    const authEmail = (user.email || "").toLowerCase();
    console.log(
      `${dryRun ? "[dry-run]" : "[execute]"} ${uid}\n` +
        `  Auth email: ${authEmail}\n` +
        `  Expected:   ${expectedEmail}\n` +
        `  Password → ${password}`,
    );
    if (authEmail !== expectedEmail.toLowerCase()) {
      console.warn("  ⚠ Auth email differs from expected label in this script.");
    }
    if (execute) {
      await auth.updateUser(uid, { password });
      console.log("  ✓ Password updated");
    }
  }

  if (dryRun) {
    console.log("\nRe-run with --execute to apply.");
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
