#!/usr/bin/env node
/**
 * Backfill categoryId / subCategoryId on all bid_projects (marketplace listings).
 *
 * Prerequisites:
 *   - `firebase login` (uses CLI access token), or
 *   - `export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccount.json"`
 *
 * Usage:
 *   cd functions && node tools/migrate-bid-project-taxonomy.js
 *   cd functions && node tools/migrate-bid-project-taxonomy.js --dry-run
 */

"use strict";

const admin = require("firebase-admin");
const { Firestore, FieldValue } = require("@google-cloud/firestore");
const { OAuth2Client } = require("google-auth-library");
const path = require("path");

async function getFirestore() {
  const projectId =
    process.env.GCLOUD_PROJECT ||
    process.env.GOOGLE_CLOUD_PROJECT ||
    "get-estimates-pk";

  if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    if (!admin.apps.length) admin.initializeApp({ projectId });
    console.log("Using GOOGLE_APPLICATION_CREDENTIALS.");
    return admin.firestore();
  }

  try {
    const os = require("os");
    const fs = require("fs");
    const configPath = path.join(
      os.homedir(),
      ".config",
      "configstore",
      "firebase-tools.json",
    );
    const cfg = JSON.parse(fs.readFileSync(configPath, "utf8"));
    const accessToken = cfg?.tokens?.access_token;
    const expiresAt = Number(cfg?.tokens?.expires_at ?? 0);
    if (accessToken && expiresAt > Date.now()) {
      const oauth2 = new OAuth2Client();
      oauth2.setCredentials({ access_token: accessToken });
      console.log("Using Firebase CLI access token (firebase login).");
      return new Firestore({ projectId, authClient: oauth2 });
    }
    console.warn(
      "Firebase CLI token missing or expired. Run: firebase login --reauth",
    );
  } catch (err) {
    console.warn("Firebase CLI credential fallback failed:", err.message);
  }

  if (!admin.apps.length) admin.initializeApp({ projectId });
  return admin.firestore();
}

function serverTimestamp() {
  return FieldValue.serverTimestamp();
}

function gcloudIdentityToken() {
  const { execSync } = require("child_process");
  try {
    return execSync("gcloud auth print-identity-token", {
      encoding: "utf8",
    }).trim();
  } catch (err) {
    throw new Error(
      "gcloud identity token unavailable. Run: gcloud auth login",
      { cause: err },
    );
  }
}

async function resolveBackfillFunctionUrl() {
  if (process.env.BACKFILL_BID_TAXONOMY_URL) {
    return process.env.BACKFILL_BID_TAXONOMY_URL;
  }
  const { execSync } = require("child_process");
  const projectId =
    process.env.GCLOUD_PROJECT ||
    process.env.GOOGLE_CLOUD_PROJECT ||
    "get-estimates-pk";
  try {
    const uri = execSync(
      `gcloud functions describe backfillBidProjectTaxonomyRun --gen2 --region=us-central1 --project=${projectId} --format="value(serviceConfig.uri)"`,
      { encoding: "utf8" },
    ).trim();
    if (uri) return uri;
  } catch (_) {
    // fall through
  }
  return `https://us-central1-${projectId}.cloudfunctions.net/backfillBidProjectTaxonomyRun`;
}

async function callRemoteMigration(dryRun) {
  const token = gcloudIdentityToken();
  const url = await resolveBackfillFunctionUrl();
  const target = dryRun
    ? `${url}${url.includes("?") ? "&" : "?"}dryRun=1`
    : url;
  const res = await fetch(target, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    },
    body: "{}",
  });
  const body = await res.text();
  if (!res.ok) {
    throw new Error(`Remote migration failed (${res.status}): ${body}`);
  }
  return JSON.parse(body);
}

async function main() {
  const dryRun = process.argv.includes("--dry-run");
  const useRemote =
    process.argv.includes("--remote") ||
    process.env.BID_TAXONOMY_MIGRATION_REMOTE === "1";

  if (useRemote) {
    console.log(
      dryRun
        ? "Remote dry-run via Cloud Function..."
        : "Remote apply via Cloud Function...",
    );
    const result = await callRemoteMigration(dryRun);
    console.log(result);
    return;
  }

  let db;
  try {
    db = await getFirestore();
  } catch (err) {
    console.warn("Local Firestore failed:", err.message);
    console.log("Falling back to Cloud Function (--remote)...");
    const result = await callRemoteMigration(dryRun);
    console.log(result);
    return;
  }

  const libPath = path.join(__dirname, "..", "lib", "bid_project_taxonomy.js");
  const { resolveBidProjectTaxonomy, taxonomyNeedsPatch } = require(libPath);

  const snap = await db.collection("bid_projects").get();
  let patched = 0;

  for (const doc of snap.docs) {
    const data = doc.data();
    const taxonomy = resolveBidProjectTaxonomy(data);
    if (!taxonomy || !taxonomyNeedsPatch(data, taxonomy)) continue;
    patched += 1;
    if (dryRun) {
      console.log(`[dry-run] ${doc.id} ->`, taxonomy);
      continue;
    }
    await doc.ref.set(
      {
        fabricatorType: taxonomy.fabricatorType,
        fabricatorTypeLabel: taxonomy.fabricatorTypeLabel,
        taxonomySource: "migration",
        taxonomyUpdatedAt: serverTimestamp(),
      },
      { merge: true },
    );
    console.log(`patched ${doc.id}`, taxonomy);
  }

  console.log(
    dryRun
      ? `Dry run: would patch ${patched} / ${snap.size} bid_projects`
      : `Patched ${patched} / ${snap.size} bid_projects`,
  );
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
