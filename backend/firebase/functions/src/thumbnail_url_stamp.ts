/**
 * Resize Images extension writes resized JPEGs to `{dir}/thumbnails/{stem}_400x400.jpeg`.
 * This function listens for those new objects and stamps the public resized URL onto
 * the matching Firestore doc(s) so the homeowner gallery can use them instead of full-res.
 */
import * as admin from "firebase-admin";
import * as functionsV1 from "firebase-functions/v1";
import {logger} from "firebase-functions";

const RESIZED_DIR_SEGMENT = "/thumbnails/";
const RESIZED_SUFFIX_RE = /_400x400\.[a-z0-9]+$/i;
const BUCKET = "get-estimates-pk.firebasestorage.app";

interface DerivedPath {
  originalDir: string;
  originalStem: string;
}

/** `products/abc/gallery/thumbnails/0_hero_400x400.jpeg` → dir=`products/abc/gallery`, stem=`0_hero`. */
function deriveOriginal(resizedPath: string): DerivedPath | null {
  const idx = resizedPath.lastIndexOf(RESIZED_DIR_SEGMENT);
  if (idx === -1) return null;
  const dir = resizedPath.slice(0, idx);
  const after = resizedPath.slice(idx + RESIZED_DIR_SEGMENT.length);
  const stem = after.replace(RESIZED_SUFFIX_RE, "");
  if (!stem || stem === after) return null;
  return {originalDir: dir, originalStem: stem};
}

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

    const derived = deriveOriginal(filePath);
    if (!derived) {
      logger.warn("onThumbnailCreated: could not derive original path", {filePath});
      return;
    }
    const {originalDir, originalStem} = derived;
    const prefix = `${originalDir}/${originalStem}.`;
    const resizedUrl = buildPublicUrl(object.bucket, filePath);

    const db = admin.firestore();
    const updates: Promise<unknown>[] = [];
    let matchCount = 0;

    const galleryDocs = await findInspirationGalleryByStoragePath(db, prefix);
    for (const doc of galleryDocs) {
      matchCount++;
      logger.info("thumbnailUrl updated", {
        collection: "inspiration_gallery",
        docId: doc.id,
        resizedUrl,
      });
      updates.push(
        doc.ref.update({
          thumbnailUrl: resizedUrl,
          previewWidth: 400,
          previewHeight: 400,
          aspectRatio: 1,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }),
      );
    }

    const productDoc = await findProductByPath(db, originalDir, originalStem);
    if (productDoc) {
      matchCount++;
      logger.info("thumbnailUrl updated", {
        collection: "products",
        docId: productDoc.id,
        resizedUrl,
      });
      updates.push(
        productDoc.ref.update({
          thumbnailUrl: resizedUrl,
          previewWidth: 400,
          previewHeight: 400,
          aspectRatio: 1,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }),
      );
    }

    if (matchCount === 0) {
      logger.warn("onThumbnailCreated: no Firestore doc matched", {filePath, prefix});
      return;
    }

    await Promise.all(updates);
  });
