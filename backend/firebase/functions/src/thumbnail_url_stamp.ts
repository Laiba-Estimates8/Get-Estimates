/**
 * Resize Images extension writes WebP derivatives to `{dir}/thumbnails/`.
 * This function listens for those new objects and stamps the public resized URL onto
 * the matching Firestore doc(s) so the homeowner gallery can use them instead of full-res.
 */
import * as admin from "firebase-admin";
import * as functionsV1 from "firebase-functions/v1";
import {logger} from "firebase-functions";
import {parseInspirationDerivativePath} from "./inspiration_media_contract";

const RESIZED_DIR_SEGMENT = "/thumbnails/";
const BUCKET = "get-estimates-pk.firebasestorage.app";

/** Public unauthenticated URL (works because MAKE_PUBLIC=true on the extension). */
function buildPublicUrl(bucket: string, path: string): string {
  return `https://storage.googleapis.com/${bucket}/${encodeURI(path)}`;
}

async function findInspirationGalleryByStoragePath(
  db: admin.firestore.Firestore,
  prefix: string,
): Promise<admin.firestore.QueryDocumentSnapshot[]> {
  const snap = await db
    .collection("inspiration_gallery")
    .where("storagePath", ">=", prefix)
    .where("storagePath", "<", prefix + "\uf8ff")
    .limit(5)
    .get();
  return snap.docs;
}

/** Products store `storagePath` only inside `images[]`; derive `productId` from the path. */
async function findProductByPath(
  db: admin.firestore.Firestore,
  originalDir: string,
  originalStem: string,
): Promise<FirebaseFirestore.DocumentSnapshot | null> {
  const segs = originalDir.split("/");
  if (segs[0] !== "products" || segs.length < 3) return null;
  const productId = segs[2];
  const doc = await db.collection("products").doc(productId).get();
  if (!doc.exists) return null;
  const data = doc.data() as Record<string, unknown> | undefined;
  const images = Array.isArray(data?.images) ?
    (data!.images as Array<Record<string, unknown>>) :
    [];
  const primary = images[0];
  const primaryPath = String(primary?.storagePath ?? "").trim();
  const prefix = `${originalDir}/${originalStem}.`;
  return primaryPath.startsWith(prefix) ? doc : null;
}

// V1 storage trigger (Google Cloud Functions Gen 1) so it can listen to the `asia1`
// multi-region bucket from `us-central1` — same approach as the resize extension itself.
export const onThumbnailCreated = functionsV1
  .region("us-central1")
  .storage.bucket(BUCKET)
  .object()
  .onFinalize(async (object) => {
    const filePath = object.name;
    if (!filePath || !filePath.includes(RESIZED_DIR_SEGMENT)) return;

    const derived = parseInspirationDerivativePath(filePath);
    if (!derived) {
      logger.warn("onThumbnailCreated: unsupported derivative", {
        extension: filePath.split(".").pop()?.toLowerCase() ?? "",
      });
      return;
    }
    const {originalDir, originalStem, size} = derived;
    const prefix = `${originalDir}/${originalStem}.`;
    const resizedUrl = buildPublicUrl(object.bucket, filePath);
    const generatedByteSize = Number(object.size ?? 0) || 0;
    const generatedMimeType = String(object.contentType ?? "image/webp");

    await admin.storage().bucket(object.bucket).file(filePath).setMetadata({
      cacheControl: "public, max-age=31536000, immutable",
    });

    const db = admin.firestore();
    const updates: Promise<unknown>[] = [];
    let matchCount = 0;

    const galleryDocs = await findInspirationGalleryByStoragePath(db, prefix);
    for (const doc of galleryDocs) {
      matchCount++;
      logger.info("thumbnailUrl updated", {
        collection: "inspiration_gallery",
        docId: doc.id,
        derivative: size,
      });
<<<<<<< HEAD
      updates.push(
        doc.ref.update({
          thumbnailUrl: resizedUrl,
          previewWidth: 400,
          previewHeight: 400,
          aspectRatio: 1,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }),
      );
=======
      const current = doc.data();
      const shared = {
        originalStoragePath: String(current.storagePath ?? "").trim(),
        contentVersion: String(current.contentVersion ?? current.storagePath ?? "").trim(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };
      updates.push(doc.ref.update(size === "400x400" ? {
        ...shared,
        thumbnailUrl: resizedUrl,
        thumbnailStoragePath: filePath,
        thumbnailMimeType: generatedMimeType,
        thumbnailByteSize: generatedByteSize,
        thumbnailWidth: 400,
        thumbnailHeight: 400,
      } : {
        ...shared,
        previewImageUrl: resizedUrl,
        previewStoragePath: filePath,
        previewMimeType: generatedMimeType,
        previewByteSize: generatedByteSize,
        previewWidth: 960,
        previewHeight: 640,
        aspectRatio: 1.5,
      }));
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
    }

    const productDoc = await findProductByPath(db, originalDir, originalStem);
    if (productDoc) {
      matchCount++;
      logger.info("thumbnailUrl updated", {
        collection: "products",
        docId: productDoc.id,
        derivative: size,
      });
<<<<<<< HEAD
      updates.push(
        productDoc.ref.update({
          thumbnailUrl: resizedUrl,
          previewWidth: 400,
          previewHeight: 400,
          aspectRatio: 1,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }),
      );
=======
      const current = productDoc.data() ?? {};
      const originalStoragePath = String(
        ((current.images as Array<Record<string, unknown>> | undefined)?.[0]
          ?.storagePath) ?? "",
      ).trim();
      const shared = {
        originalStoragePath,
        contentVersion: String(current.contentVersion ?? originalStoragePath).trim(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };
      updates.push(productDoc.ref.update(size === "400x400" ? {
        ...shared,
        thumbnailUrl: resizedUrl,
        thumbnailStoragePath: filePath,
        thumbnailMimeType: generatedMimeType,
        thumbnailByteSize: generatedByteSize,
        thumbnailWidth: 400,
        thumbnailHeight: 400,
      } : {
        ...shared,
        previewImageUrl: resizedUrl,
        previewStoragePath: filePath,
        previewMimeType: generatedMimeType,
        previewByteSize: generatedByteSize,
        previewWidth: 960,
        previewHeight: 640,
        aspectRatio: 1.5,
      }));
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
    }

    if (matchCount === 0) {
      logger.warn("onThumbnailCreated: no Firestore doc matched", {
        derivative: size,
        extension: filePath.split(".").pop()?.toLowerCase() ?? "",
      });
      return;
    }

    await Promise.all(updates);
  });
