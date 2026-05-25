#!/usr/bin/env node
/**
 * One-time backfill: re-upload every active inspiration_gallery image so the
 * `storage-resize-images` extension regenerates its 400x400 thumbnail. The
 * `onThumbnailCreated` Cloud Function then stamps `thumbnailUrl` onto the doc.
 *
 * Prerequisites:
 *   1. Resize extension already deployed (IMG_SIZES=400x400, IMAGE_TYPE=jpeg).
 *   2. `onThumbnailCreated` Cloud Function already deployed.
 *   3. `firebase-admin` installed:
 *        cd apps/admin-panel/scripts && npm install
 *   4. Credentials (pick one):
 *        a) Application Default Credentials (recommended):
 *             gcloud auth application-default login
 *           Your Google account must have `roles/datastore.user` and
 *           `roles/storage.objectAdmin` on project `get-estimates-pk`.
 *        b) Service-account JSON:
 *             export GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json
 *           The service account needs the same roles as above.
 *
 * Usage:
 *   node retrigger_thumbnails.js --dry-run         # list candidates only
 *   node retrigger_thumbnails.js                   # re-upload all
 *   node retrigger_thumbnails.js --limit=10        # process first 10 only
 */

"use strict";

const admin = require("firebase-admin");

const PROJECT_ID = "get-estimates-pk";
const BUCKET_NAME = "get-estimates-pk.firebasestorage.app";
const COLLECTION = "inspiration_gallery";
const RESIZE_SUFFIX = "_400x400.jpeg";
const DELAY_BETWEEN_UPLOADS_MS = 2000;

function parseFlags(argv) {
  const flags = { dryRun: false, limit: Infinity };
  for (const arg of argv.slice(2)) {
    if (arg === "--dry-run") flags.dryRun = true;
    else if (arg.startsWith("--limit=")) {
      const n = Number.parseInt(arg.slice("--limit=".length), 10);
      if (Number.isFinite(n) && n > 0) flags.limit = n;
    }
  }
  return flags;
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

/** `products/abc/gallery/0_hero.jpg` → dir=`products/abc/gallery`, stem=`0_hero`. */
function splitStoragePath(storagePath) {
  const lastSlash = storagePath.lastIndexOf("/");
  if (lastSlash < 0) return null;
  const dir = storagePath.slice(0, lastSlash);
  const filename = storagePath.slice(lastSlash + 1);
  const dot = filename.lastIndexOf(".");
  const stem = dot > 0 ? filename.slice(0, dot) : filename;
  if (!dir || !stem) return null;
  return { dir, stem, filename };
}

function thumbnailPathFor(storagePath) {
  const split = splitStoragePath(storagePath);
  if (!split) return null;
  return `${split.dir}/thumbnails/${split.stem}${RESIZE_SUFFIX}`;
}

function hasApplicationDefaultCredentials() {
  const fs = require("fs");
  const path = require("path");
  const os = require("os");
  const adcPath =
    process.env.GOOGLE_APPLICATION_CREDENTIALS ||
    path.join(
      os.homedir(),
      ".config",
      "gcloud",
      "application_default_credentials.json",
    );
  try {
    return fs.existsSync(adcPath);
  } catch (_) {
    return false;
  }
}

async function main() {
  const flags = parseFlags(process.argv);

  if (!hasApplicationDefaultCredentials()) {
    console.error(
      "ERROR: no Google credentials found. Either:\n" +
        "  • Run: gcloud auth application-default login   (recommended)\n" +
        "  • Or:  export GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json",
    );
    process.exit(1);
  }

  admin.initializeApp({ projectId: PROJECT_ID, storageBucket: BUCKET_NAME });
  const db = admin.firestore();
  const bucket = admin.storage().bucket(BUCKET_NAME);

  console.log(
    `[retrigger_thumbnails] project=${PROJECT_ID} bucket=${BUCKET_NAME} ` +
      `dryRun=${flags.dryRun} limit=${flags.limit === Infinity ? "all" : flags.limit}`,
  );

  const snap = await db
    .collection(COLLECTION)
    .where("status", "==", "active")
    .get();

  console.log(`[retrigger_thumbnails] scanning ${snap.size} active docs`);

  const candidates = [];
  for (const doc of snap.docs) {
    const data = doc.data();
    const storagePath = String(data.storagePath || "").trim();
    if (!storagePath) {
      console.warn(`  skip ${doc.id}: no storagePath field`);
      continue;
    }
    if (storagePath.includes("/thumbnails/")) {
      console.warn(`  skip ${doc.id}: storagePath already points at a thumbnail`);
      continue;
    }
    candidates.push({ docId: doc.id, storagePath });
  }

  console.log(`[retrigger_thumbnails] ${candidates.length} candidates with storagePath`);

  const work = candidates.slice(0, flags.limit);
  let triggered = 0;
  let skipped = 0;
  let errors = 0;

  for (let i = 0; i < work.length; i++) {
    const { docId, storagePath } = work[i];
    const tag = `[${i + 1}/${work.length}]`;
    const thumbPath = thumbnailPathFor(storagePath);
    if (!thumbPath) {
      console.warn(`${tag} ${docId}: cannot derive thumbnail path from ${storagePath}`);
      errors++;
      continue;
    }

    try {
      const [thumbExists] = await bucket.file(thumbPath).exists();
      if (thumbExists) {
        console.log(`${tag} skip ${docId}: thumbnail already exists (${thumbPath})`);
        skipped++;
        continue;
      }

      const originalFile = bucket.file(storagePath);
      const [originalExists] = await originalFile.exists();
      if (!originalExists) {
        console.warn(`${tag} skip ${docId}: original missing in Storage (${storagePath})`);
        errors++;
        continue;
      }

      console.log(`${tag} triggering thumbnail for: ${storagePath}`);
      if (flags.dryRun) {
        triggered++;
        continue;
      }

      const [metadata] = await originalFile.getMetadata();
      const [buffer] = await originalFile.download();
      await originalFile.save(buffer, {
        resumable: false,
        metadata: {
          contentType: metadata.contentType || "image/jpeg",
          cacheControl: metadata.cacheControl,
          metadata: {
            ...(metadata.metadata || {}),
            retriggerThumbnailAt: new Date().toISOString(),
          },
        },
      });
      triggered++;

      if (i < work.length - 1) {
        await sleep(DELAY_BETWEEN_UPLOADS_MS);
      }
    } catch (err) {
      console.error(`${tag} ERROR ${docId}: ${err && err.message ? err.message : err}`);
      errors++;
    }
  }

  console.log("");
  console.log(
    `Done. Triggered: ${triggered}, Skipped (already exists): ${skipped}, Errors: ${errors}`,
  );
  if (flags.dryRun) {
    console.log("(dry-run — no uploads performed)");
  } else if (triggered > 0) {
    console.log(
      "Allow ~30–60 seconds for the resize extension and `onThumbnailCreated` to run, then verify Firestore docs have updated `thumbnailUrl` fields.",
    );
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
