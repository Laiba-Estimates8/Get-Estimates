import {randomUUID} from "node:crypto";
import * as admin from "firebase-admin";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import sharp from "sharp";

export function canUploadCatalogDraft(uid: string, user: Record<string, unknown>): boolean {
  if (uid === "s2agUHKHhqgYRK8RVCRP60Axqvk2" || user.isAdmin === true) return true;
  const roles = [user.role, ...(Array.isArray(user.roles) ? user.roles : [])]
    .filter((v): v is string => typeof v === "string").map((v) => v.toLowerCase());
  return roles.some((role) => ["admin", "support", "superadmin", "super_admin", "cto", "mag", "magmanager"].includes(role));
}

export function decodeCatalogDraftImage(draftId: unknown, base64: unknown): Buffer {
  if (typeof draftId !== "string" || !/^[a-zA-Z0-9_-]{1,160}$/.test(draftId) ||
      typeof base64 !== "string" || base64.length > 14_000_000 ||
      !/^[A-Za-z0-9+/]+={0,2}$/.test(base64)) {
    throw new HttpsError("invalid-argument", "A valid draft and image are required.");
  }
  const bytes = Buffer.from(base64, "base64");
  if (bytes.length === 0 || bytes.length > 10 * 1024 * 1024 || bytes.toString("base64") !== base64) {
    throw new HttpsError("invalid-argument", "Draft images must be no larger than 10 MB.");
  }
  return bytes;
}

// Use the GCS Admin SDK, not Firebase client upload, so a public bearer download
// token is never minted for an unpublished review image.
export const uploadCatalogDraftMedia = onCall({memory: "512MiB", maxInstances: 3, concurrency: 1, timeoutSeconds: 120}, async (request) => {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in to upload draft images.");
  const user = await admin.firestore().collection("users").doc(uid).get();
  if (!canUploadCatalogDraft(uid, user.data() ?? {})) {
    throw new HttpsError("permission-denied", "Catalog reviewer access is required.");
  }
  const draftId = request.data?.draftId;
  const bytes = decodeCatalogDraftImage(draftId, request.data?.imageBase64);
  const draft = await admin.firestore().collection("product_drafts").doc(draftId).get();
  const legacy = draft.exists ? draft : await admin.firestore().collection("drafts").doc(draftId).get();
  if (!legacy.exists || legacy.data()?.publishedProductId) {
    throw new HttpsError("failed-precondition", "An unpublished draft is required.");
  }
  let format;
  try { format = (await sharp(bytes, {limitInputPixels: 40_000_000}).metadata()).format; }
  catch (_) { throw new HttpsError("invalid-argument", "The selected file is not a supported image."); }
  if (!format || !["jpeg", "png", "webp"].includes(format)) {
    throw new HttpsError("invalid-argument", "Use a JPEG, PNG, or WebP image.");
  }
  const bucket = admin.storage().bucket();
  const storagePath = `catalog_draft_media/${draftId}/${randomUUID()}.${format}`;
  await bucket.file(storagePath).save(bytes, {resumable: false,
    preconditionOpts: {ifGenerationMatch: 0},
    metadata: {contentType: `image/${format}`, cacheControl: "private,no-store"},
  });
  return {storagePath, imageUrl: `https://firebasestorage.googleapis.com/v0/b/${bucket.name}/o/${encodeURIComponent(storagePath)}?alt=media`};
});
