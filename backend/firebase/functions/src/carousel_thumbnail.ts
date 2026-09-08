import {createHash, randomUUID} from "node:crypto";
import * as admin from "firebase-admin";
import {getDownloadURL} from "firebase-admin/storage";
import sharp from "sharp";

export const CAROUSEL_BUCKET = "get-estimates-pk.firebasestorage.app";
export const CAROUSEL_PREFIX = "carousel_thumbnails/v1/";
const MAX_SOURCE_BYTES = 25 * 1024 * 1024;

export function carouselSourcePath(value: unknown): string {
  if (typeof value !== "string" || !value.trim()) return "";
  let path = value.trim();
  if (/^(https?:|gs:)/.test(path)) {
    try {
      const uri = new URL(path);
      if (uri.protocol === "gs:" && uri.hostname === CAROUSEL_BUCKET) {
        path = decodeURIComponent(uri.pathname.slice(1));
      } else if (uri.hostname === "firebasestorage.googleapis.com" &&
          uri.pathname.startsWith(`/v0/b/${CAROUSEL_BUCKET}/o/`)) {
        path = decodeURIComponent(uri.pathname.split("/o/")[1]);
      } else if (uri.hostname === "storage.googleapis.com" &&
          uri.pathname.startsWith(`/${CAROUSEL_BUCKET}/`)) {
        path = decodeURIComponent(uri.pathname.slice(CAROUSEL_BUCKET.length + 2));
      } else return "";
    } catch (_) { return ""; }
  }
  if (!/^(product_drafts|catalog_draft_media|products|inspiration_gallery)\//.test(path) ||
      path.split("/").includes("..") || path.includes("/thumbnails/")) return "";
  return path;
}

export function carouselSourceCandidates(data: Record<string, unknown>): string[] {
  const values: unknown[] = [data.originalStoragePath, data.storagePath,
    data.originalImageUrl, data.imageUrl, data.storageUrl];
  for (const image of Array.isArray(data.images) ? data.images : []) {
    if (image && typeof image === "object") {
      const row = image as Record<string, unknown>;
      values.push(row.storagePath, row.downloadUrl, row.url, row.storageUrl);
    } else values.push(image);
  }
  values.push(data.fallbackImageUrl, data.previewImageUrl, data.thumbnailUrl);
  return [...new Set(values.map(carouselSourcePath).filter(Boolean))];
}

export async function resizeCarouselThumbnail(bytes: Buffer): Promise<{
  data: Buffer; width: number; height: number;
}> {
  const result = await sharp(bytes, {limitInputPixels: 40_000_000})
    .rotate().resize(400, 400, {fit: "inside", withoutEnlargement: true})
    .webp({quality: 80}).toBuffer({resolveWithObject: true});
  return {data: result.data, width: result.info.width, height: result.info.height};
}

// Only called after a source has passed the published/active visibility checks.
// Original bytes never leave the backend; only the small derivative is exposed.
export async function ensureCarouselThumbnail(
  data: Record<string, unknown>,
): Promise<Record<string, unknown>> {
  const bucket = admin.storage().bucket(CAROUSEL_BUCKET);
  for (const path of carouselSourceCandidates(data)) {
    const source = bucket.file(path);
    let metadata;
    try { [metadata] = await source.getMetadata(); } catch (error) {
      if ((error as {code?: number}).code === 404) continue;
      throw error;
    }
    if (!String(metadata.contentType).startsWith("image/") ||
        Number(metadata.size) > MAX_SOURCE_BYTES) continue;
    const hash = createHash("sha256").update(`${path}:${metadata.generation}:v1`).digest("hex");
    const outputPath = `${CAROUSEL_PREFIX}${hash}.webp`;
    const output = bucket.file(outputPath);
    let outputMeta;
    try { [outputMeta] = await output.getMetadata(); } catch (error) {
      if ((error as {code?: number}).code !== 404) throw error;
    }
    if (!outputMeta) {
      const [bytes] = await source.download();
      let thumbnail;
      try { thumbnail = await resizeCarouselThumbnail(bytes); } catch (_) {
        // Invalid image bytes are not a transient failure and must not loop retries.
        continue;
      }
      try { await output.save(thumbnail.data, {
        resumable: false,
        preconditionOpts: {ifGenerationMatch: 0},
        metadata: {
          contentType: "image/webp", cacheControl: "public,max-age=31536000,immutable",
          metadata: {firebaseStorageDownloadTokens: randomUUID(),
            width: String(thumbnail.width), height: String(thumbnail.height)},
        },
      }); } catch (error) {
        // Another publisher may have produced the same immutable derivative.
        if ((error as {code?: number}).code !== 412) throw error;
      }
      [outputMeta] = await output.getMetadata();
    }
    const width = Number(outputMeta.metadata?.width);
    const height = Number(outputMeta.metadata?.height);
    if (!(width > 0 && width <= 400 && height > 0 && height <= 400)) {
      throw new Error("Invalid carousel derivative dimensions");
    }
    return {carouselThumbnailReady: true, carouselThumbnail: {
      url: await getDownloadURL(output), storagePath: outputPath, width, height,
      byteSize: Number(outputMeta.size), contentVersion: hash,
    }};
  }
  return {carouselThumbnailReady: false, carouselThumbnail: null};
}
