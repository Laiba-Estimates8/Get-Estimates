import { INSPIRATION_GALLERY as FALLBACK_GALLERY } from "../data/furnitureDemo";

const ACTIVE_DOCS_CACHE_TTL_MS = 10 * 60 * 1000;
const LEGACY_SCAN_PAGE_SIZE = 400;
const MAX_GALLERY_DOCS = 200;

let cachedGalleryResult = null;
let cachedGalleryAt = 0;
let galleryFetchInFlight = null;

function readEnv(name) {
  return import.meta.env?.[name]?.toString().trim() ?? "";
}

function slugToLabel(value) {
  if (!value) return "";

  return value
    .replace(/[_-]+/g, " ")
    .replace(/\b\w/g, (match) => match.toUpperCase());
}

function shuffle(array) {
  const next = [...array];
  for (let index = next.length - 1; index > 0; index -= 1) {
    const randomIndex = Math.floor(Math.random() * (index + 1));
    [next[index], next[randomIndex]] = [next[randomIndex], next[index]];
  }
  return next;
}

function firestoreValueToJs(value) {
  if (!value || typeof value !== "object") return null;
  if ("stringValue" in value) return value.stringValue;
  if ("integerValue" in value) return Number(value.integerValue);
  if ("doubleValue" in value) return Number(value.doubleValue);
  if ("booleanValue" in value) return Boolean(value.booleanValue);
  if ("nullValue" in value) return null;
  if ("timestampValue" in value) return value.timestampValue;
  if ("arrayValue" in value) {
    return (value.arrayValue.values ?? []).map(firestoreValueToJs);
  }
  if ("mapValue" in value) {
    const entries = Object.entries(value.mapValue.fields ?? {});
    return Object.fromEntries(entries.map(([key, child]) => [key, firestoreValueToJs(child)]));
  }
  return null;
}

function normalizeGsUrl(value) {
  if (!value || !value.startsWith("gs://")) return value;

  const withoutScheme = value.slice(5);
  const slashIndex = withoutScheme.indexOf("/");
  if (slashIndex === -1) return value;

  const bucket = withoutScheme.slice(0, slashIndex);
  const objectPath = withoutScheme.slice(slashIndex + 1);
  return `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encodeURIComponent(objectPath)}?alt=media`;
}

function firstNonEmpty(values) {
  return values.find((value) => typeof value === "string" && value.trim())?.trim() ?? "";
}

function normalizeTags(rawTags) {
  return (Array.isArray(rawTags) ? rawTags : [])
    .map((tag) => tag?.toString().trim())
    .filter(Boolean)
    .filter((tag) => !tag.includes(":") && !tag.includes("："));
}

function isUserVisibleTag(raw) {
  const tag = raw?.toString().trim() ?? "";
  if (!tag || tag.includes(":") || tag.includes("：")) return false;

  const lower = tag.toLowerCase();
  const hiddenPrefixes = [
    "exterior_plot",
    "window_type",
    "wardrobe_subcat",
    "ceiling_room",
    "space_room",
    "railings_line",
    "pillar",
  ];

  return !hiddenPrefixes.some((prefix) => lower === prefix || lower.startsWith(`${prefix}:`));
}

function readStringList(value) {
  if (!Array.isArray(value)) return [];
  return value.map((item) => item?.toString().trim()).filter(Boolean);
}

function isResizedThumbnailUri(value) {
  const input = value?.toString().trim().toLowerCase() ?? "";
  if (!input) return false;
  return (
    input.includes("/thumbnails/") ||
    input.includes("_400x400.") ||
    input.includes("_200x200.") ||
    input.includes("_600x600.")
  );
}

function resolvePrimaryImageUri(fields) {
  for (const key of [
    "imageCode",
    "imageUrl",
    "photoUrl",
    "thumbnailUrl",
    "url",
    "image",
    "src",
    "previewUrl",
  ]) {
    const value = normalizeGsUrl(fields[key]?.toString().trim());
    if (value) return value;
  }
  return "";
}

function collectImageUris(fields) {
  const nestedImages = Array.isArray(fields.images)
    ? fields.images
        .map((item) => {
          if (!item || typeof item !== "object") return "";
          return normalizeGsUrl((item.imageCode ?? item.url ?? "").toString().trim());
        })
        .filter(Boolean)
    : [];

  const extras = [
    ...readStringList(fields.imageUrls).map(normalizeGsUrl),
    ...readStringList(fields.imageCodes).map(normalizeGsUrl),
    ...nestedImages,
  ].filter(Boolean);

  const primary = resolvePrimaryImageUri(fields);
  const out = [];

  for (const value of extras) {
    if (!out.includes(value)) out.push(value);
  }

  if (primary && !out.includes(primary) && (out.length === 0 || !isResizedThumbnailUri(primary))) {
    out.unshift(primary);
  }

  return out;
}

function heroAndFallbackForGalleryTile(fields, galleryImageUrls) {
  const thumbnail = normalizeGsUrl(fields.thumbnailUrl?.toString().trim());
  const fullSize = galleryImageUrls[0] ?? resolvePrimaryImageUri(fields);

  if (thumbnail && fullSize && thumbnail !== fullSize) {
    return { displayUri: thumbnail, fallbackUri: fullSize };
  }

  return { displayUri: fullSize, fallbackUri: "" };
}

function readTimestampMillis(raw) {
  if (!raw) return 0;
  if (typeof raw === "string") {
    const millis = Date.parse(raw);
    return Number.isFinite(millis) ? millis : 0;
  }
  return 0;
}

function isActiveForGallery(fields) {
  const status = (fields.status ?? "").toString().trim().toLowerCase();
  return !status || status === "active";
}

function isVisibleToWebsite(targetApps) {
  if (!Array.isArray(targetApps) || targetApps.length === 0) return true;
  return targetApps.includes("website") || targetApps.includes("homeowner");
}

/// Architecture listings are only browsable via the dedicated Architecture flow,
/// so they are excluded from the general inspiration gallery (mirrors
/// `inspirationRowIsArchitectureCategory` in the homeowner app).
function isArchitectureRow(item) {
  if ((item.categoryId ?? "").toString().toLowerCase().trim() === "architecture") {
    return true;
  }
  return (item.allTags ?? []).some(
    (tag) => tag.toString().toLowerCase().trim().startsWith("exterior_plot:"),
  );
}

function readDocUpdatedAtMs(doc) {
  const ts = doc?.fields?.updatedAt?.timestampValue;
  if (typeof ts === "string") {
    const millis = Date.parse(ts);
    return Number.isFinite(millis) ? millis : 0;
  }
  return 0;
}

/// In-memory sort (newest [updatedAt] first) then cap, matching the homeowner
/// app. Server-side `orderBy('updatedAt')` is intentionally avoided so rows
/// missing [updatedAt] are not silently excluded.
function sortAndCapGalleryDocs(docs) {
  const sorted = [...docs].sort(
    (left, right) => readDocUpdatedAtMs(right) - readDocUpdatedAtMs(left),
  );
  return sorted.length > MAX_GALLERY_DOCS
    ? sorted.slice(0, MAX_GALLERY_DOCS)
    : sorted;
}

/// Legacy fallback: a broad capped read used when no `status == active` rows are
/// returned, or when the primary query fails. Mirrors the Flutter `limit(400)`
/// scan that keeps only active/empty-status rows.
async function fetchLegacyGalleryDocuments(projectId, apiKey) {
  const endpoint =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/inspiration_gallery?pageSize=${LEGACY_SCAN_PAGE_SIZE}&key=${apiKey}`;

  const response = await fetch(endpoint);
  if (!response.ok) {
    throw new Error(`Firestore legacy gallery fetch failed with ${response.status}`);
  }

  const payload = await response.json();
  return (payload.documents ?? []).filter((doc) => {
    const status = doc?.fields?.status?.stringValue;
    return isActiveForGallery({ status });
  });
}

/// Primary loader: a single-field `status == active` query (so docs missing
/// [updatedAt] are still included), falling back to a capped scan when empty or
/// on failure. Mirrors `fetchActiveInspirationGalleryDocuments`.
async function fetchActiveGalleryDocuments(projectId, apiKey) {
  const endpoint =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:runQuery?key=${apiKey}`;

  try {
    const response = await fetch(endpoint, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        structuredQuery: {
          from: [{ collectionId: "inspiration_gallery" }],
          where: {
            fieldFilter: {
              field: { fieldPath: "status" },
              op: "EQUAL",
              value: { stringValue: "active" },
            },
          },
        },
      }),
    });

    if (!response.ok) {
      throw new Error(`Firestore gallery runQuery failed with ${response.status}`);
    }

    const payload = await response.json();
    const docs = (Array.isArray(payload) ? payload : [])
      .map((entry) => entry.document)
      .filter(Boolean);

    if (docs.length > 0) return docs;

    // Legacy rows: missing or differently-cased status (older admin imports).
    return await fetchLegacyGalleryDocuments(projectId, apiKey);
  } catch (error) {
    // Primary load failed; try the capped read before giving up.
    return await fetchLegacyGalleryDocuments(projectId, apiKey);
  }
}

function interleaveByCategory(items, categoryKey) {
  if (items.length <= 1) return items;

  const buckets = new Map();
  for (const item of items) {
    const key = (categoryKey(item) || "uncategorized").toString().trim().toLowerCase() || "uncategorized";
    const bucket = buckets.get(key) ?? [];
    bucket.push(item);
    buckets.set(key, bucket);
  }

  if (buckets.size <= 1) {
    return shuffle(items);
  }

  const shuffledBuckets = new Map(
    [...buckets.entries()].map(([key, bucket]) => [key, shuffle(bucket)]),
  );
  const keys = shuffle([...shuffledBuckets.keys()]);
  const mixed = [];

  while ([...shuffledBuckets.values()].some((bucket) => bucket.length > 0)) {
    for (const key of keys) {
      const bucket = shuffledBuckets.get(key);
      if (bucket?.length) mixed.push(bucket.shift());
    }
  }

  return mixed;
}

function mapFallbackItem(item) {
  return {
    id: item.id,
    title: item.title,
    description: item.description,
    imageUrl: item.image,
    fallbackImageUrl: "",
    galleryImageUrls: [item.image],
    categoryId: item.categoryId,
    categoryLabel: item.categoryLabel,
    subCategoryId: "",
    subCategoryLabel: "",
    tags: normalizeTags(item.tags),
    allTags: [...new Set([
      ...normalizeTags(item.tags),
      item.tag,
      item.categoryLabel,
    ].filter(Boolean))],
    primaryTag: item.tag,
    productId: "",
    targetApps: ["website", "homeowner"],
    height: item.height,
  };
}

function heightFromIndex(index) {
  const cycle = ["tall", "medium", "medium", "short"];
  return cycle[index % cycle.length];
}

function mapFirestoreDocument(doc, index) {
  const fields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
  );

  const galleryImageUrls = collectImageUris(fields);
  const hero = heroAndFallbackForGalleryTile(fields, galleryImageUrls);
  if (!hero.displayUri) return null;

  const rawTags = readStringList(fields.tags);
  const visibleTags = rawTags.filter(isUserVisibleTag);
  const categoryId = fields.categoryId?.toString().trim() ?? "";
  const subCategoryId = fields.subCategoryId?.toString().trim() ?? "";
  const category = fields.category?.toString().trim() ?? "";
  const subCategory = fields.subCategory?.toString().trim() ?? "";
  const categoryLabel = firstNonEmpty([
    category,
    slugToLabel(categoryId),
  ]);
  const subCategoryLabel = firstNonEmpty([
    subCategory,
    slugToLabel(subCategoryId),
  ]);
  const allTags = [...new Set([
    ...rawTags,
    (fields.tag ?? "").toString().trim(),
    category,
    subCategory,
  ].filter(Boolean))];

  return {
    id: doc.name?.split("/").pop() ?? `gallery-${index}`,
    title: firstNonEmpty([fields.title?.toString().trim(), `Design ${index + 1}`]),
    description: fields.description?.toString().trim() ?? "",
    status: (fields.status ?? "").toString().trim(),
    imageUrl: hero.displayUri,
    fallbackImageUrl: hero.fallbackUri,
    galleryImageUrls,
    categoryId,
    categoryLabel,
    subCategoryId,
    subCategoryLabel,
    category,
    subCategory,
    tags: visibleTags,
    allTags,
    primaryTag: firstNonEmpty([
      visibleTags[0],
      (fields.tag ?? "").toString().trim(),
      subCategoryLabel,
      categoryLabel,
      "Design",
    ]),
    productId: fields.productId?.toString().trim() ?? "",
    targetApps: Array.isArray(fields.targetApps) ? fields.targetApps : [],
    updatedAtMs: readTimestampMillis(fields.updatedAt),
    height: heightFromIndex(index),
  };
}

function mapProductDocument(doc, fallbackId = "") {
  const fields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
  );

  return {
    id: fallbackId || doc.name?.split("/").pop() || "",
    status: (fields.status ?? "").toString().trim(),
    price: typeof fields.price === "number" ? fields.price : null,
    materialPricePerSqft:
      typeof fields.materialPricePerSqft === "number" ? fields.materialPricePerSqft : null,
    description: fields.description?.toString().trim() ?? "",
    tags: normalizeTags(fields.tags),
    imageUrls: collectImageUris(fields),
  };
}

export function getFallbackInspirationGallery() {
  return FALLBACK_GALLERY.map(mapFallbackItem);
}

export function getInspirationGalleryConfig() {
  return {
    projectId: readEnv("VITE_FIREBASE_PROJECT_ID"),
    apiKey: readEnv("VITE_FIREBASE_WEB_API_KEY"),
  };
}

async function loadInspirationGallery() {
  const { projectId, apiKey } = getInspirationGalleryConfig();

  if (!projectId || !apiKey) {
    return {
      items: getFallbackInspirationGallery(),
      source: "fallback",
      error: "Missing Firebase env configuration.",
    };
  }

  // 1. Fetch raw `inspiration_gallery` docs (status == active, legacy fallback).
  // 2. Sort newest-first by updatedAt and cap to 200 at the doc level.
  // 3. Parse, then drop rows hidden from the website, architecture rows, and
  //    docs with no resolvable image. productId is carried as metadata only —
  //    the gallery never fetches products/{id}.
  const rawDocs = sortAndCapGalleryDocs(
    await fetchActiveGalleryDocuments(projectId, apiKey),
  );

  const visibleItems = rawDocs
    .map(mapFirestoreDocument)
    .filter(Boolean)
    .filter((item) => isActiveForGallery(item))
    .filter((item) => isVisibleToWebsite(item.targetApps))
    .filter((item) => !isArchitectureRow(item));

  const interleaved = interleaveByCategory(
    visibleItems,
    (item) => item.categoryId?.trim() || item.categoryLabel?.trim(),
  );

  return {
    items: interleaved.length > 0 ? interleaved : getFallbackInspirationGallery(),
    source: interleaved.length > 0 ? "firebase" : "fallback",
    error: interleaved.length > 0 ? "" : "No published inspiration gallery items were returned.",
  };
}

export async function fetchInspirationGallery() {
  const now = Date.now();
  if (cachedGalleryResult && now - cachedGalleryAt < ACTIVE_DOCS_CACHE_TTL_MS) {
    return cachedGalleryResult;
  }

  // Dedupe concurrent loads so a burst of callers shares one Firestore round-trip.
  if (galleryFetchInFlight) {
    return galleryFetchInFlight;
  }

  galleryFetchInFlight = loadInspirationGallery()
    .then((result) => {
      cachedGalleryResult = result;
      cachedGalleryAt = Date.now();
      galleryFetchInFlight = null;
      return result;
    })
    .catch((error) => {
      galleryFetchInFlight = null;
      throw error;
    });

  return galleryFetchInFlight;
}

export async function fetchInspirationProductDetails(itemId) {
  const { projectId, apiKey } = getInspirationGalleryConfig();
  const fallback = getFallbackInspirationGallery().find((item) => item.id === itemId) ?? null;

  if (!projectId || !apiKey || !itemId) {
    return { item: fallback, product: null, source: "fallback" };
  }

  const galleryEndpoint =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/inspiration_gallery/${itemId}?key=${apiKey}`;

  const galleryResponse = await fetch(galleryEndpoint);
  if (!galleryResponse.ok) {
    return { item: fallback, product: null, source: "fallback" };
  }

  const galleryDoc = await galleryResponse.json();
  const item = mapFirestoreDocument(galleryDoc, 0) ?? fallback;
  if (
    !item ||
    !isActiveForGallery(item) ||
    !isVisibleToWebsite(item.targetApps)
  ) {
    return { item: null, product: null, source: "firebase" };
  }

  let product = null;
  if (item.productId) {
    const productEndpoint =
      `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/products/${item.productId}?key=${apiKey}`;
    const productResponse = await fetch(productEndpoint);
    if (productResponse.ok) {
      const productDoc = await productResponse.json();
      product = mapProductDocument(productDoc, item.productId);
    }
  }

  return { item, product, source: "firebase" };
}
