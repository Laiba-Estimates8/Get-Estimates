import * as admin from "firebase-admin";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
<<<<<<< HEAD
=======
import {
  InspirationFeedSurface,
  inspirationFeedVisibility,
  inspirationFeedVisibilityField,
  lightweightInspirationFeedDto,
} from "./inspiration_feed_contract";
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2

const FEED_COLLECTION = "inspiration_feed";
const DEFAULT_PAGE_SIZE = 8;
const MAX_PAGE_SIZE = 10;

type SourceKind = "gallery" | "product";
type SourceRecord = Record<string, unknown>;

function text(value: unknown): string {
  return String(value ?? "").trim();
}

function stringList(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  return [...new Set(value.map(text).filter(Boolean))];
}

function normalized(value: unknown): string {
  return text(value).toLowerCase().replace(/&/g, "and")
    .replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
}

function isActive(data: SourceRecord): boolean {
  const status = text(data.status).toLowerCase();
  return !status || status === "active" || status === "published";
}

function firstString(data: SourceRecord, keys: string[]): string {
  for (const key of keys) {
    const value = text(data[key]);
    if (value) return value;
  }
  return "";
}

function imageList(data: SourceRecord): string[] {
  const out = new Set<string>();
  const add = (value: unknown) => {
    const candidate = text(value);
    if (!candidate) return;
    if (/^(https?:|gs:\/\/|data:image\/)/i.test(candidate)) {
      out.add(candidate);
      return;
    }
    if (!candidate.startsWith('assets/')) {
      out.add(`gs://get-estimates-pk.firebasestorage.app/${candidate.replace(/^\/+/, '')}`);
    }
  };
  add(data.thumbnailUrl);
  add(data.previewImageUrl);
  add(data.imageUrl);
  add(data.storageUrl);
  const images = Array.isArray(data.images) ? data.images : [];
  for (const raw of images) {
    if (raw && typeof raw === "object") {
      const image = raw as SourceRecord;
      add(image.thumbnailUrl);
      add(image.downloadUrl);
      add(image.url);
      add(image.storageUrl);
      add(image.storagePath);
    } else {
      add(raw);
    }
  }
  return [...out];
}

function numeric(data: SourceRecord, keys: string[]): number | null {
  for (const key of keys) {
    const value = Number(data[key]);
    if (Number.isFinite(value) && value > 0) return value;
  }
  return null;
}

function buildFeedRecord(
  kind: SourceKind,
  sourceId: string,
  data: SourceRecord,
): SourceRecord {
  const urls = imageList(data);
  const thumbnailUrl = firstString(data, ["thumbnailUrl", "previewImageUrl"]);
  const fallbackImageUrl = urls.find((url) => url !== thumbnailUrl) ?? thumbnailUrl;
  const categoryId = normalized(data.categoryId || data.category);
  const subCategoryId = normalized(data.subCategoryId || data.subCategory);
  const displayTags = stringList(data.categoryTags ?? data.displayTags ?? data.tags);
  const allTags = stringList([
    ...displayTags,
    ...stringList(data.allTags),
    text(data.category),
    text(data.subCategory),
  ]);
  const title = firstString(data, ["title", "name"]);
  const description = firstString(data, ["descriptionText", "description"]);
  const width = numeric(data, ["previewWidth", "imageWidth", "width"]);
  const height = numeric(data, ["previewHeight", "imageHeight", "height"]);
  const explicitRatio = numeric(data, ["aspectRatio", "previewAspectRatio", "imageAspectRatio"]);
  const aspectRatio = explicitRatio ?? (width && height ? width / height : 1);
  const productId = kind === "product" ? sourceId : text(data.productId);
<<<<<<< HEAD
=======
  const visibility = inspirationFeedVisibility(data.targetApps);
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
  const searchText = [title, description, categoryId, subCategoryId, ...allTags]
    .join(" ").toLowerCase();
  const updatedAt = data.updatedAt instanceof admin.firestore.Timestamp ?
    data.updatedAt : admin.firestore.Timestamp.now();

  return {
<<<<<<< HEAD
    schemaVersion: 1,
=======
    schemaVersion: 2,
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
    sourceKind: kind,
    sourceId,
    productId,
    title: title || `${kind === "gallery" ? "Design" : "Product"} ${sourceId.slice(0, 6)}`,
    description,
    category: text(data.category),
    categoryId,
    subCategory: text(data.subCategory),
    subCategoryId,
    displayTags,
    allTags,
    searchText,
    status: "active",
<<<<<<< HEAD
    thumbnailUrl: thumbnailUrl || fallbackImageUrl,
=======
    ...visibility,
    thumbnailUrl: thumbnailUrl || fallbackImageUrl,
    thumbnailStoragePath: text(data.thumbnailStoragePath),
    previewImageUrl: firstString(data, ["previewImageUrl", "thumbnailUrl"]),
    previewStoragePath: text(data.previewStoragePath),
    originalStoragePath: firstString(data, ["originalStoragePath", "storagePath"]),
    contentVersion: firstString(data, ["contentVersion", "sourceUpdatedAt"]),
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
    fallbackImageUrl,
    galleryImageUrls: urls,
    previewWidth: width ?? 400,
    previewHeight: height ?? 400,
    aspectRatio: Math.max(0.6, Math.min(1.8, aspectRatio)),
    isArchitecture: categoryId === "architecture" ||
      allTags.some((tag) => normalized(tag) === "architecture"),
    updatedAt,
    sourceUpdatedAt: updatedAt,
  };
}

async function linkedGalleryExists(productId: string): Promise<boolean> {
  if (!productId) return false;
  const snap = await admin.firestore().collection("inspiration_gallery")
    .where("productId", "==", productId).limit(10).get();
  return snap.docs.some((doc) => isActive(doc.data()));
}

async function syncProduct(productId: string): Promise<void> {
  const db = admin.firestore();
  const feedRef = db.collection(FEED_COLLECTION).doc(`product_${productId}`);
  const product = await db.collection("products").doc(productId).get();
  if (!product.exists || !isActive(product.data() ?? {}) || await linkedGalleryExists(productId)) {
    await feedRef.delete().catch(() => undefined);
    return;
  }
  await feedRef.set(buildFeedRecord("product", productId, product.data() ?? {}));
}

async function syncGallery(galleryId: string, beforeProductId = ""): Promise<void> {
  const db = admin.firestore();
  const feedRef = db.collection(FEED_COLLECTION).doc(`gallery_${galleryId}`);
  const gallery = await db.collection("inspiration_gallery").doc(galleryId).get();
  const data = gallery.data() ?? {};
  const productId = text(data.productId);
  if (!gallery.exists || !isActive(data)) {
    await feedRef.delete().catch(() => undefined);
  } else {
    await feedRef.set(buildFeedRecord("gallery", galleryId, data));
    if (productId) {
      await db.collection(FEED_COLLECTION).doc(`product_${productId}`).delete().catch(() => undefined);
    }
  }
  for (const id of new Set([beforeProductId, productId].filter(Boolean))) {
    await syncProduct(id);
  }
}

export const syncInspirationFeedFromGallery = onDocumentWritten(
  "inspiration_gallery/{itemId}",
  async (event) => {
    const beforeProductId = text(event.data?.before.data()?.productId);
    await syncGallery(String(event.params.itemId), beforeProductId);
  },
);

export const syncInspirationFeedFromProduct = onDocumentWritten(
  "products/{productId}",
  async (event) => syncProduct(String(event.params.productId)),
);

function encodeCursor(updatedAtMs: number, id: string): string {
  return Buffer.from(JSON.stringify({updatedAtMs, id}), "utf8").toString("base64url");
}

function decodeCursor(raw: unknown): {updatedAtMs: number; id: string} | null {
  const value = text(raw);
  if (!value) return null;
  try {
    const decoded = JSON.parse(Buffer.from(value, "base64url").toString("utf8")) as SourceRecord;
    const updatedAtMs = Number(decoded.updatedAtMs);
    const id = text(decoded.id);
    return Number.isFinite(updatedAtMs) && id ? {updatedAtMs, id} : null;
  } catch (_) {
    throw new HttpsError("invalid-argument", "Invalid inspiration page cursor.");
  }
}

export const listInspirationFeed = onCall(async (request) => {
  const input = (request.data ?? {}) as SourceRecord;
  const pageSize = Math.max(1, Math.min(MAX_PAGE_SIZE, Number(input.pageSize) || DEFAULT_PAGE_SIZE));
  const surface = text(input.surface).toLowerCase();
  const query = text(input.query).toLowerCase();
  const categoryId = normalized(input.categoryId);
  const subCategoryId = normalized(input.subCategoryId);
  const tags = stringList(input.tags).map((tag) => tag.toLowerCase());
  const cursor = decodeCursor(input.cursor);
<<<<<<< HEAD
  const snapshot = await admin.firestore().collection(FEED_COLLECTION)
    .where("status", "==", "active").get();

  const matching = snapshot.docs.filter((doc) => {
    const data = doc.data();
    if (!text(data.thumbnailUrl)) return false;
    if (surface === "homeowner_carousel" && data.isArchitecture === true) return false;
    if (categoryId && text(data.categoryId) !== categoryId) return false;
    if (subCategoryId && text(data.subCategoryId) !== subCategoryId) return false;
    const rowTags = stringList(data.allTags).map((tag) => tag.toLowerCase());
    if (tags.some((tag) => !rowTags.includes(tag))) return false;
    return !query || text(data.searchText).includes(query);
  }).sort((a, b) => {
    const aMs = (a.data().updatedAt as admin.firestore.Timestamp | undefined)?.toMillis() ?? 0;
    const bMs = (b.data().updatedAt as admin.firestore.Timestamp | undefined)?.toMillis() ?? 0;
    return bMs - aMs || b.id.localeCompare(a.id);
  });

  const afterCursor = cursor ? matching.filter((doc) => {
    const ms = (doc.data().updatedAt as admin.firestore.Timestamp | undefined)?.toMillis() ?? 0;
    return ms < cursor.updatedAtMs || (ms === cursor.updatedAtMs && doc.id.localeCompare(cursor.id) < 0);
  }) : matching;
  const pageDocs = afterCursor.slice(0, pageSize);
=======
  const supportedSurfaces = new Set<InspirationFeedSurface>([
    "homeowner_carousel",
    "fabricator_carousel",
    "designer_carousel",
  ]);
  if (!supportedSurfaces.has(surface as InspirationFeedSurface)) {
    throw new HttpsError("invalid-argument", "Unsupported inspiration surface.");
  }
  if (query || tags.length > 0 || categoryId || subCategoryId) {
    throw new HttpsError(
      "invalid-argument",
      "Carousel filtering is not supported by this endpoint.",
    );
  }

  const typedSurface = surface as InspirationFeedSurface;
  const visibilityField = inspirationFeedVisibilityField(typedSurface);
  let baseQuery: FirebaseFirestore.Query = admin.firestore()
    .collection(FEED_COLLECTION)
    .where("status", "==", "active")
    .where(visibilityField, "==", true);
  if (typedSurface === "homeowner_carousel") {
    baseQuery = baseQuery.where("isArchitecture", "==", false);
  }
  let pageQuery = baseQuery
    .orderBy("updatedAt", "desc")
    .orderBy(admin.firestore.FieldPath.documentId(), "desc");
  if (cursor) {
    pageQuery = pageQuery.startAfter(
      admin.firestore.Timestamp.fromMillis(cursor.updatedAtMs),
      cursor.id,
    );
  }
  const [pageSnapshot, countSnapshot] = await Promise.all([
    pageQuery.limit(pageSize + 1).get(),
    baseQuery.count().get(),
  ]);
  const hasMore = pageSnapshot.docs.length > pageSize;
  const pageDocs = pageSnapshot.docs.slice(0, pageSize);
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
  const last = pageDocs.at(-1);
  const nextCursor = last ? encodeCursor(
    (last.data().updatedAt as admin.firestore.Timestamp | undefined)?.toMillis() ?? 0,
    last.id,
  ) : "";

  return {
<<<<<<< HEAD
    schemaVersion: 1,
    items: pageDocs.map((doc) => ({id: doc.id, ...doc.data()})),
    totalCount: matching.length,
    nextCursor,
    hasMore: afterCursor.length > pageDocs.length,
=======
    schemaVersion: 2,
    items: pageDocs.map((doc) => lightweightInspirationFeedDto(doc.id, doc.data())),
    totalCount: countSnapshot.data().count,
    nextCursor,
    hasMore,
>>>>>>> 1b83a38ccf45dea0bd1b39dfd2beed5f8eafc4a2
  };
});

export async function backfillInspirationFeedInternal(): Promise<{written: number}> {
  const db = admin.firestore();
  const [gallery, products] = await Promise.all([
    db.collection("inspiration_gallery").get(),
    db.collection("products").get(),
  ]);
  let written = 0;
  for (const doc of gallery.docs) {
    await syncGallery(doc.id);
    written++;
  }
  for (const doc of products.docs) {
    await syncProduct(doc.id);
    written++;
  }
  return {written};
}

export const backfillInspirationFeed = onCall(async (request) => {
  const token = (request.auth?.token ?? {}) as Record<string, unknown>;
  const isAdmin = token.admin === true || token.support === true || token.superAdmin === true;
  if (!isAdmin) throw new HttpsError("permission-denied", "Admin access required.");
  return backfillInspirationFeedInternal();
});
