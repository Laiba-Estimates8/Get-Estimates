import * as admin from "firebase-admin";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {isDeepStrictEqual} from "node:util";
import {ensureCarouselThumbnail} from "./carousel_thumbnail";
import {
  InspirationFeedSurface,
  inspirationFeedVisibility,
  inspirationFeedVisibilityField,
  lightweightInspirationFeedDto,
} from "./inspiration_feed_contract";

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
  const visibility = inspirationFeedVisibility(data.targetApps);
  const searchText = [title, description, categoryId, subCategoryId, ...allTags]
    .join(" ").toLowerCase();
  const updatedAt = data.updatedAt instanceof admin.firestore.Timestamp ?
    data.updatedAt : admin.firestore.Timestamp.now();

  return {
    schemaVersion: 3,
    carouselThumbnailReady: false,
    carouselThumbnail: null,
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
    ...visibility,
    thumbnailUrl: thumbnailUrl || fallbackImageUrl,
    thumbnailStoragePath: text(data.thumbnailStoragePath),
    previewImageUrl: firstString(data, ["previewImageUrl", "thumbnailUrl"]),
    previewStoragePath: text(data.previewStoragePath),
    originalStoragePath: firstString(data, ["originalStoragePath", "storagePath"]),
    contentVersion: firstString(data, ["contentVersion", "sourceUpdatedAt"]),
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

function catalogContentChanged(before?: SourceRecord, after?: SourceRecord): boolean {
  const content = (record?: SourceRecord) => {
    if (!record) return null;
    const copy = {...record};
    for (const key of ["updatedAt", "viewCount", "views", "lastViewedAt", "likeCount", "likes"]) delete copy[key];
    return copy;
  };
  return !isDeepStrictEqual(content(before), content(after));
}

async function refreshCarouselThumbnail(feedRef: FirebaseFirestore.DocumentReference): Promise<void> {
  const feed = await feedRef.get();
  if (!feed.exists) return;
  const record = feed.data()!;
  const collection = record.sourceKind === "gallery" ? "inspiration_gallery" : "products";
  const sourceRef = admin.firestore().collection(collection).doc(record.sourceId);
  const source = await sourceRef.get();
  if (!source.exists || !isActive(source.data()!)) return;
  const thumbnail = await ensureCarouselThumbnail(source.data()!);
  // Storage work stays outside the transaction; changed/withdrawn sources cannot
  // publish a stale thumbnail or recreate a deleted feed record.
  await admin.firestore().runTransaction(async (tx) => {
    const currentSource = await tx.get(sourceRef);
    const currentFeed = await tx.get(feedRef);
    if (!currentSource.updateTime?.isEqual(source.updateTime!) ||
        !currentFeed.updateTime?.isEqual(feed.updateTime!)) return;
    tx.update(feedRef, thumbnail);
  });
}

async function syncProduct(productId: string, invalidateCatalog = true): Promise<void> {
  const db = admin.firestore();
  const feedRef = db.collection(FEED_COLLECTION).doc(`product_${productId}`);
  await db.runTransaction(async (tx) => {
  const product = await tx.get(db.collection("products").doc(productId));
  const galleries = await tx.get(db.collection("inspiration_gallery").where("productId", "==", productId).limit(10));
  if (invalidateCatalog) tx.set(db.doc("catalog_state/current"), {updatedAt: admin.firestore.FieldValue.serverTimestamp()});
  if (!product.exists || !isActive(product.data() ?? {}) || galleries.docs.some((doc) => isActive(doc.data()))) {
    tx.delete(feedRef);
    return;
  }
  tx.set(feedRef, buildFeedRecord("product", productId, product.data() ?? {}));
  });
  await refreshCarouselThumbnail(feedRef);
}

async function syncGallery(galleryId: string, beforeProductId = "", invalidateCatalog = true): Promise<void> {
  const db = admin.firestore();
  const feedRef = db.collection(FEED_COLLECTION).doc(`gallery_${galleryId}`);
  const productId = await db.runTransaction(async (tx) => {
  const gallery = await tx.get(db.collection("inspiration_gallery").doc(galleryId));
  const data = gallery.data() ?? {};
  const productId = text(data.productId);
  if (invalidateCatalog) tx.set(db.doc("catalog_state/current"), {updatedAt: admin.firestore.FieldValue.serverTimestamp()});
  if (!gallery.exists || !isActive(data)) {
    tx.delete(feedRef);
  } else {
    tx.set(feedRef, buildFeedRecord("gallery", galleryId, data));
    if (productId) {
      tx.delete(db.collection(FEED_COLLECTION).doc(`product_${productId}`));
    }
  }
  return productId;
  });
  await refreshCarouselThumbnail(feedRef);
  for (const id of new Set([beforeProductId, productId].filter(Boolean))) {
    await syncProduct(id, false);
  }
}

export const syncInspirationFeedFromGallery = onDocumentWritten(
  "inspiration_gallery/{itemId}",
  async (event) => {
    const beforeProductId = text(event.data?.before.data()?.productId);
    await syncGallery(String(event.params.itemId), beforeProductId,
      catalogContentChanged(event.data?.before.data(), event.data?.after.data()));
  },
);

export const syncInspirationFeedFromProduct = onDocumentWritten(
  "products/{productId}",
  async (event) => syncProduct(String(event.params.productId),
    catalogContentChanged(event.data?.before.data(), event.data?.after.data())),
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
  const baseQuery: FirebaseFirestore.Query = admin.firestore()
    .collection(FEED_COLLECTION)
    .where("status", "==", "active")
    .where("carouselThumbnailReady", "==", true)
    .where("categoryId", "==", "space_designer")
    .where(visibilityField, "==", true);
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
  const last = pageDocs.at(-1);
  const nextCursor = last ? encodeCursor(
    (last.data().updatedAt as admin.firestore.Timestamp | undefined)?.toMillis() ?? 0,
    last.id,
  ) : "";

  return {
    schemaVersion: 3,
    items: pageDocs.map((doc) => lightweightInspirationFeedDto(doc.id, doc.data())),
    totalCount: countSnapshot.data().count,
    nextCursor,
    hasMore,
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
