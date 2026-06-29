#!/usr/bin/env node
/**
 * One-time backfill for inspiration_gallery tag fields.
 *
 * Purpose:
 *   Repair legacy gallery rows that are missing tags so the Inspiration Gallery
 *   cards and preview modal can render chips consistently.
 *
 * Strategy:
 *   1. Keep existing tags[] when present.
 *   2. If tags[] is empty, fall back to tag, subCategory, category.
 *   3. If productId exists, merge tags from the linked products/{id} document.
 *   4. Save a normalized tags[] array and tag = first tag.
 *
 * Usage:
 *   node backfill_gallery_tags.js --dry-run
 *   node backfill_gallery_tags.js
 *   node backfill_gallery_tags.js --limit=25
 *
 * Credentials:
 *   Uses Application Default Credentials or GOOGLE_APPLICATION_CREDENTIALS.
 *   The authenticated account needs Firestore read/write access.
 */

"use strict";

const admin = require("firebase-admin");

const PROJECT_ID = "get-estimates-pk";
const COLLECTION = "inspiration_gallery";

function parseFlags(argv) {
  const flags = { dryRun: false, limit: Infinity };
  for (const arg of argv.slice(2)) {
    if (arg === "--dry-run") {
      flags.dryRun = true;
      continue;
    }
    if (arg.startsWith("--limit=")) {
      const n = Number.parseInt(arg.slice("--limit=".length), 10);
      if (Number.isFinite(n) && n > 0) flags.limit = n;
    }
  }
  return flags;
}

function normalizeList(values) {
  const out = [];
  const seen = new Set();
  for (const value of values) {
    const s = String(value ?? "").trim();
    if (!s) continue;
    const key = s.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    out.push(s);
  }
  return out;
}

function fallbackTagsFromRow(row) {
  return normalizeList([
    ...(Array.isArray(row.tags) ? row.tags : []),
    row.tag,
    row.subCategory,
    row.category,
  ]);
}

async function main() {
  const flags = parseFlags(process.argv);

  admin.initializeApp({ projectId: PROJECT_ID });
  const db = admin.firestore();

  console.log(
    `[backfill_gallery_tags] project=${PROJECT_ID} dryRun=${flags.dryRun} limit=${flags.limit === Infinity ? "all" : flags.limit}`,
  );

  const gallerySnap = await db.collection(COLLECTION).get();
  console.log(`[backfill_gallery_tags] scanning ${gallerySnap.size} gallery docs`);

  const productCache = new Map();
  const work = [];

  for (const docSnap of gallerySnap.docs) {
    const data = docSnap.data() || {};
    const existingTags = normalizeList(Array.isArray(data.tags) ? data.tags : []);
    const productId = String(data.productId ?? "").trim();

    let merged = [...existingTags];

    if (!merged.length && productId) {
      let productData = productCache.get(productId);
      if (productData === undefined) {
        const productSnap = await db.collection("products").doc(productId).get();
        productData = productSnap.exists ? (productSnap.data() || {}) : null;
        productCache.set(productId, productData);
      }
      if (productData) {
        merged = normalizeList([
          ...(Array.isArray(productData.tags) ? productData.tags : []),
          productData.tag,
          productData.subCategoryLabel,
          productData.categoryLabel,
        ]);
      }
    }

    if (!merged.length) {
      merged = fallbackTagsFromRow(data);
    }

    if (!merged.length) {
      merged = normalizeList([data.title, data.subCategory, data.category, "General"]);
    }

    const nextTag = String(merged[0] ?? "").trim();
    const currentTag = String(data.tag ?? "").trim();
    const currentTagsJson = JSON.stringify(existingTags);
    const nextTagsJson = JSON.stringify(merged);

    if (currentTagsJson === nextTagsJson && currentTag === nextTag) continue;

    work.push({ id: docSnap.id, data, merged, nextTag });
  }

  console.log(`[backfill_gallery_tags] ${work.length} docs need tag repair`);

  let updated = 0;
  let skipped = 0;
  let failed = 0;

  for (let i = 0; i < work.length; i += 1) {
    const row = work[i];
    const tag = `[${i + 1}/${work.length}]`;
    const patch = {
      tags: row.merged,
      tag: row.nextTag,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };

    try {
      console.log(`${tag} ${flags.dryRun ? "dry-run" : "update"} ${row.id}: ${row.merged.join(" | ")}`);
      if (flags.dryRun) {
        skipped += 1;
        continue;
      }
      await db.collection(COLLECTION).doc(row.id).set(patch, { merge: true });
      updated += 1;
    } catch (err) {
      failed += 1;
      console.error(`${tag} ERROR ${row.id}: ${err && err.message ? err.message : err}`);
    }
  }

  console.log("");
  console.log(`Done. Updated: ${updated}, Dry-run skipped: ${skipped}, Errors: ${failed}`);
  if (flags.dryRun) {
    console.log("(dry-run — no writes performed)");
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
