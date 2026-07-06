"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
exports.onThumbnailCreated = void 0;
/**
 * Resize Images extension writes resized JPEGs to `{dir}/thumbnails/{stem}_400x400.jpeg`.
 * This function listens for those new objects and stamps the public resized URL onto
 * the matching Firestore doc(s) so the homeowner gallery can use them instead of full-res.
 */
const admin = __importStar(require("firebase-admin"));
const functionsV1 = __importStar(require("firebase-functions/v1"));
const firebase_functions_1 = require("firebase-functions");
const RESIZED_DIR_SEGMENT = "/thumbnails/";
const RESIZED_SUFFIX_RE = /_400x400\.[a-z0-9]+$/i;
const BUCKET = "get-estimates-pk.firebasestorage.app";
/** `products/abc/gallery/thumbnails/0_hero_400x400.jpeg` → dir=`products/abc/gallery`, stem=`0_hero`. */
function deriveOriginal(resizedPath) {
    const idx = resizedPath.lastIndexOf(RESIZED_DIR_SEGMENT);
    if (idx === -1)
        return null;
    const dir = resizedPath.slice(0, idx);
    const after = resizedPath.slice(idx + RESIZED_DIR_SEGMENT.length);
    const stem = after.replace(RESIZED_SUFFIX_RE, "");
    if (!stem || stem === after)
        return null;
    return { originalDir: dir, originalStem: stem };
}
/** Public unauthenticated URL (works because MAKE_PUBLIC=true on the extension). */
function buildPublicUrl(bucket, path) {
    return `https://storage.googleapis.com/${bucket}/${encodeURI(path)}`;
}
async function findInspirationGalleryByStoragePath(db, prefix) {
    const snap = await db
        .collection("inspiration_gallery")
        .where("storagePath", ">=", prefix)
        .where("storagePath", "<", prefix + "\uf8ff")
        .limit(5)
        .get();
    return snap.docs;
}
/** Products store `storagePath` only inside `images[]`; derive `productId` from the path. */
async function findProductByPath(db, originalDir, originalStem) {
    const segs = originalDir.split("/");
    if (segs[0] !== "products" || segs.length < 3)
        return null;
    const productId = segs[2];
    const doc = await db.collection("products").doc(productId).get();
    if (!doc.exists)
        return null;
    const data = doc.data();
    const images = Array.isArray(data?.images) ?
        data.images :
        [];
    const primary = images[0];
    const primaryPath = String(primary?.storagePath ?? "").trim();
    const prefix = `${originalDir}/${originalStem}.`;
    return primaryPath.startsWith(prefix) ? doc : null;
}
// V1 storage trigger (Google Cloud Functions Gen 1) so it can listen to the `asia1`
// multi-region bucket from `us-central1` — same approach as the resize extension itself.
exports.onThumbnailCreated = functionsV1
    .region("us-central1")
    .storage.bucket(BUCKET)
    .object()
    .onFinalize(async (object) => {
    const filePath = object.name;
    if (!filePath || !filePath.includes(RESIZED_DIR_SEGMENT))
        return;
    const derived = deriveOriginal(filePath);
    if (!derived) {
        firebase_functions_1.logger.warn("onThumbnailCreated: could not derive original path", { filePath });
        return;
    }
    const { originalDir, originalStem } = derived;
    const prefix = `${originalDir}/${originalStem}.`;
    const resizedUrl = buildPublicUrl(object.bucket, filePath);
    const db = admin.firestore();
    const updates = [];
    let matchCount = 0;
    const galleryDocs = await findInspirationGalleryByStoragePath(db, prefix);
    for (const doc of galleryDocs) {
        matchCount++;
        firebase_functions_1.logger.info("thumbnailUrl updated", {
            collection: "inspiration_gallery",
            docId: doc.id,
            resizedUrl,
        });
        updates.push(doc.ref.update({
            thumbnailUrl: resizedUrl,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }));
    }
    const productDoc = await findProductByPath(db, originalDir, originalStem);
    if (productDoc) {
        matchCount++;
        firebase_functions_1.logger.info("thumbnailUrl updated", {
            collection: "products",
            docId: productDoc.id,
            resizedUrl,
        });
        updates.push(productDoc.ref.update({
            thumbnailUrl: resizedUrl,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }));
    }
    if (matchCount === 0) {
        firebase_functions_1.logger.warn("onThumbnailCreated: no Firestore doc matched", { filePath, prefix });
        return;
    }
    await Promise.all(updates);
});
//# sourceMappingURL=thumbnail_url_stamp.js.map