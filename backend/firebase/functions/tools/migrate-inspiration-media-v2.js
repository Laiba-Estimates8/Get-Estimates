#!/usr/bin/env node

"use strict";

const admin = require("firebase-admin");

const PROJECT_ID = "get-estimates-pk";
const BUCKET_NAME = "get-estimates-pk.firebasestorage.app";
const THUMBNAIL_SIZE = "400x400";
const PREVIEW_SIZE = "960x640";

function flags(argv) {
  return {
    execute: argv.includes("--execute"),
    limit: Number(
      argv.find((value) => value.startsWith("--limit="))?.split("=")[1] || 0,
    ),
  };
}

function derivativePath(storagePath, size, extension = "webp") {
  const slash = storagePath.lastIndexOf("/");
  if (slash < 0 || storagePath.includes("/thumbnails/")) return "";
  const directory = storagePath.slice(0, slash);
  const filename = storagePath.slice(slash + 1);
  const dot = filename.lastIndexOf(".");
  const stem = dot > 0 ? filename.slice(0, dot) : filename;
  return directory && stem
    ? `${directory}/thumbnails/${stem}_${size}.${extension}`
    : "";
}

function publicUrl(path) {
  return `https://storage.googleapis.com/${BUCKET_NAME}/${encodeURI(path)}`;
}

function sourceStoragePath(collection, data) {
  if (collection === "inspiration_gallery") {
    return String(data.storagePath || data.originalStoragePath || "").trim();
  }
  const images = Array.isArray(data.images) ? data.images : [];
  return String(images[0]?.storagePath || data.originalStoragePath || "").trim();
}

async function main() {
  const options = flags(process.argv.slice(2));
  admin.initializeApp({projectId: PROJECT_ID, storageBucket: BUCKET_NAME});
  const db = admin.firestore();
  const bucket = admin.storage().bucket();
  const records = [];

  for (const collection of ["inspiration_gallery", "products"]) {
    const snapshot = await db.collection(collection).get();
    for (const doc of snapshot.docs) {
      const data = doc.data();
      const originalPath = sourceStoragePath(collection, data);
      const thumbnailPath = derivativePath(originalPath, THUMBNAIL_SIZE);
      const previewPath = derivativePath(originalPath, PREVIEW_SIZE);
      const legacyThumbnailPath = derivativePath(originalPath, THUMBNAIL_SIZE, "jpeg");
      if (!thumbnailPath || !previewPath) continue;
      records.push({
        collection,
        doc,
        data,
        originalPath,
        thumbnailPath,
        previewPath,
        legacyThumbnailPath,
      });
    }
  }

  const work = options.limit > 0 ? records.slice(0, options.limit) : records;
  let updated = 0;
  let retriggered = 0;
  let missingOriginal = 0;
  let ready = 0;
  let plannedRetriggers = 0;
  for (const record of work) {
    const thumbnail = bucket.file(record.thumbnailPath);
    const preview = bucket.file(record.previewPath);
    const legacyThumbnail = bucket.file(record.legacyThumbnailPath);
    const [thumbnailExists] = await thumbnail.exists();
    const [previewExists] = await preview.exists();
    const [legacyThumbnailExists] = await legacyThumbnail.exists();
    const original = bucket.file(record.originalPath);
    const [originalExists] = await original.exists();
    const needsRetrigger = !thumbnailExists || !previewExists;
    if (!needsRetrigger) ready++;
    if (needsRetrigger && originalExists) plannedRetriggers++;
    console.log(
      `${record.collection}/${record.doc.id} tile=${thumbnailExists} preview=${previewExists} ` +
      `legacyTile=${legacyThumbnailExists} original=${originalExists}`,
    );
    if (!options.execute) continue;

    if (thumbnailExists) {
      await thumbnail.setMetadata({
        cacheControl: "public, max-age=31536000, immutable",
      });
    }
    if (previewExists) {
      await preview.setMetadata({
        cacheControl: "public, max-age=31536000, immutable",
      });
    }
    if (needsRetrigger && originalExists) {
      const [metadata] = await original.getMetadata();
      const [bytes] = await original.download();
      await original.save(bytes, {
        resumable: false,
        metadata: {
          contentType: metadata.contentType || "image/jpeg",
          cacheControl: "public, max-age=31536000, immutable",
          metadata: {
            ...(metadata.metadata || {}),
            mediaV2RetriggeredAt: new Date().toISOString(),
          },
        },
      });
      retriggered++;
    } else if (!originalExists) {
      missingOriginal++;
      continue;
    }

    const [originalMetadata] = await original.getMetadata();
    const patch = {
      originalStoragePath: record.originalPath,
      contentVersion: record.originalPath,
      originalMimeType: String(originalMetadata.contentType || ""),
      originalByteSize: Number(originalMetadata.size || 0),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (thumbnailExists) {
      const [metadata] = await thumbnail.getMetadata();
      Object.assign(patch, {
        thumbnailStoragePath: record.thumbnailPath,
        thumbnailUrl: publicUrl(record.thumbnailPath),
        thumbnailMimeType: String(metadata.contentType || "image/webp"),
        thumbnailByteSize: Number(metadata.size || 0),
        thumbnailWidth: 400,
        thumbnailHeight: 400,
      });
    } else if (legacyThumbnailExists) {
      const [metadata] = await legacyThumbnail.getMetadata();
      Object.assign(patch, {
        thumbnailStoragePath: record.legacyThumbnailPath,
        thumbnailUrl: publicUrl(record.legacyThumbnailPath),
        thumbnailMimeType: String(metadata.contentType || "image/jpeg"),
        thumbnailByteSize: Number(metadata.size || 0),
        thumbnailWidth: 400,
        thumbnailHeight: 400,
      });
    }
    if (previewExists) {
      const [metadata] = await preview.getMetadata();
      Object.assign(patch, {
        previewStoragePath: record.previewPath,
        previewImageUrl: publicUrl(record.previewPath),
        previewMimeType: String(metadata.contentType || "image/webp"),
        previewByteSize: Number(metadata.size || 0),
        previewWidth: 960,
        previewHeight: 640,
        aspectRatio: 1.5,
      });
    }
    await record.doc.ref.update(patch);
    updated++;
  }

  console.log(JSON.stringify({
    mode: options.execute ? "execute" : "dry-run",
    scanned: records.length,
    processed: work.length,
    updated,
    retriggered,
    ready,
    plannedRetriggers,
    missingOriginal,
  }, null, 2));
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
