import { INSPIRATION_GALLERY as FALLBACK_GALLERY } from "../data/furnitureDemo.js";

const GALLERY_REVALIDATE_INTERVAL_MS = 5 * 60 * 1000;
const INITIAL_GALLERY_PAGE_SIZE = 120;
const GALLERY_SCAN_PAGE_SIZE = 300;
const BACKGROUND_SCAN_DELAY_MS = 1200;
const DEFAULT_FIREBASE_PROJECT_ID = "get-estimates-pk";
const DEFAULT_FIREBASE_WEB_API_KEY = "AIzaSyBX7GXW_JgTvpFjNcbnLi0OTCQGdozXJgM";
// Gallery cards only need lightweight list data. Product descriptions, full
// image arrays, and markup assets are fetched from the document details route.
const GALLERY_CARD_FIELD_MASKS = [
  "status",
  "updatedAt",
  "imageCode",
  "imageUrl",
  "thumbnailUrl",
  "title",
  "name",
  "tags",
  "searchKeywords",
  "categoryTags",
  "displayTags",
  "tag",
  "categoryId",
  "subCategoryId",
  "category",
  "subCategory",
  "productId",
  "targetApps",
];
const PRODUCT_CARD_FIELD_MASKS = [
  ...GALLERY_CARD_FIELD_MASKS,
  "photoUrl",
  "url",
  "image",
  "src",
  "previewUrl",
  "primaryImageUrl",
  "mainImageUrl",
  "mainViewUrl",
  "main_view",
  "galleryImageUrls",
  "imageUrls",
  "imageCodes",
  "images",
  "imageRoles",
  "description",
  "descriptionText",
];

let cachedGalleryResult = null;
let cachedGalleryAt = 0;
let galleryFetchInFlight = null;
let galleryRefreshInFlight = null;
const gallerySubscribers = new Set();

function readEnv(name) {
  return import.meta.env?.[name]?.toString().trim() ?? "";
}

function fieldMaskQuery(fields) {
  return fields.map((field) => `&mask.fieldPaths=${encodeURIComponent(field)}`).join("");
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

function escapeDescriptionHtml(text) {
  return String(text ?? "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;");
}

function plainTextToDescriptionHtml(text) {
  const value = String(text ?? "").trim();
  if (!value) return "";
  if (/<\/?(?:h|h[1-6]|p|br|strong|b|em|i|u|ul|ol|li)\b[^>]*>/i.test(value)) {
    return value.replace(/<\/?h>/gi, (tag) => (tag.startsWith("</") ? "</h4>" : "<h4>"));
  }
  return value
    .split(/\n{2,}/)
    .map((part) => part.trim())
    .filter(Boolean)
    .map((part) => `<p>${escapeDescriptionHtml(part).replace(/\n/g, "<br>")}</p>`)
    .join("");
}

function normalizeDescriptionHtml(html, text) {
  return firstNonEmpty([
    html?.toString().trim(),
    plainTextToDescriptionHtml(text),
  ]);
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

function legacyAdminSelectedTags(tags) {
  return normalizeTags(tags).filter((tag) =>
    isUserVisibleTag(tag) && /[A-Z]/.test(tag),
  );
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

function imageUriFromRef(ref) {
  if (!ref || typeof ref !== "object") return "";
  return normalizeGsUrl(
    (ref.imageCode ?? ref.url ?? ref.imageUrl ?? ref.src ?? ref.previewUrl ?? "").toString().trim(),
  );
}

function markupUriFromRef(ref) {
  if (!ref || typeof ref !== "object") return "";
  return normalizeGsUrl(
    (
      ref.markupUrl ??
      ref.markupImageUrl ??
      ref.markedImageUrl ??
      ref.watermarkUrl ??
      ref.watermarkImageUrl ??
      ref.overlayUrl ??
      ref.overlayImageUrl ??
      ""
    ).toString().trim(),
  );
}

function decodeLower(value) {
  const lower = String(value ?? "").toLowerCase();
  try {
    return decodeURIComponent(lower);
  } catch {
    return lower;
  }
}

function imageRolePriority(fields, ref, uri) {
  const roleParts = [];

  if (ref && typeof ref === "object") {
    for (const key of ["role", "type", "view", "slot", "name", "fileName", "filename", "originalName", "label"]) {
      roleParts.push(ref[key]);
    }
  }

  const imageRoles = fields.imageRoles && typeof fields.imageRoles === "object" ? fields.imageRoles : {};
  const lowerUri = String(uri ?? "").toLowerCase();
  const decodedUri = decodeLower(uri);

  for (const [rawName, rawRole] of Object.entries(imageRoles)) {
    const name = String(rawName ?? "").trim();
    const safeName = name.replace(/[^a-zA-Z0-9._-]/g, "_");
    const lowerName = name.toLowerCase();
    const lowerSafeName = safeName.toLowerCase();
    if (
      (lowerName && (decodedUri.includes(lowerName) || lowerUri.includes(lowerName))) ||
      (lowerSafeName && (decodedUri.includes(lowerSafeName) || lowerUri.includes(lowerSafeName)))
    ) {
      roleParts.push(rawRole, name);
    }
  }

  const roleText = roleParts.map((part) => String(part ?? "").toLowerCase()).join(" ");
  const uriText = decodedUri || lowerUri;
  const combinedText = `${roleText} ${uriText}`;

  if (
    combinedText.includes("main_view") ||
    combinedText.includes("main-view") ||
    combinedText.includes("main_image") ||
    combinedText.includes("main-image") ||
    combinedText.includes("main image")
  ) {
    return 0;
  }

  const hasPlainMain = roleParts.some((part) => {
    const raw = String(part ?? "").trim().toLowerCase();
    if (!raw) return false;
    const base = raw.split(/[\\/]/).pop()?.replace(/\.[a-z0-9]+$/i, "") ?? raw;
    return base === "main" || raw === "main";
  });

  return hasPlainMain ? 1 : 2;
}

function resolvePrimaryImageUri(fields) {
  for (const key of [
    "mainViewUrl",
    "main_view",
    "mainImageUrl",
    "primaryImageUrl",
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
  const candidates = [];
  const add = (value, ref = null) => {
    const uri = normalizeGsUrl(value?.toString().trim());
    if (uri) candidates.push({ uri, ref });
  };

  for (const key of ["imageUrls", "galleryImageUrls", "imageCodes"]) {
    readStringList(fields[key]).forEach((uri) => add(uri));
  }

  if (Array.isArray(fields.images)) {
    fields.images.forEach((item) => {
      if (item && typeof item === "object") {
        add(imageUriFromRef(item), item);
      } else {
        add(item, item);
      }
    });
  }

  const sortedCandidates = candidates
    .map((candidate, index) => ({
      ...candidate,
      index,
      priority: imageRolePriority(fields, candidate.ref, candidate.uri),
    }))
    .sort((left, right) => left.priority - right.priority || left.index - right.index);

  const primary = resolvePrimaryImageUri(fields);
  const out = [];

  for (const { uri } of sortedCandidates) {
    if (!out.includes(uri)) out.push(uri);
  }

  if (primary && !out.includes(primary) && (out.length === 0 || !isResizedThumbnailUri(primary))) {
    const primaryPriority = imageRolePriority(fields, null, primary);
    const firstPriority = out.length > 0 ? imageRolePriority(fields, null, out[0]) : 2;
    if (out.length === 0 || primaryPriority < firstPriority) {
      out.unshift(primary);
    } else {
      out.push(primary);
    }
  }

  if (primary && out.includes(primary)) {
    const primaryPriority = imageRolePriority(fields, null, primary);
    const firstPriority = out.length > 0 ? imageRolePriority(fields, null, out[0]) : 2;
    if (primaryPriority < firstPriority) {
      out.splice(out.indexOf(primary), 1);
      out.unshift(primary);
    }
  }

  if (primary && out.length === 0) {
    out.unshift(primary);
  }

  return out;
}

function collectMarkupUris(fields, imageUris = []) {
  const directMarkup = firstNonEmpty([
    normalizeGsUrl(fields.markupUrl?.toString().trim()),
    normalizeGsUrl(fields.markupImageUrl?.toString().trim()),
    normalizeGsUrl(fields.markedImageUrl?.toString().trim()),
    normalizeGsUrl(fields.watermarkUrl?.toString().trim()),
    normalizeGsUrl(fields.watermarkImageUrl?.toString().trim()),
  ]);
  const byImage = {};

  if (directMarkup && imageUris[0]) {
    byImage[imageUris[0]] = directMarkup;
  }

  const alignedMarkupUris = [
    ...readStringList(fields.markupImageUrls),
    ...readStringList(fields.markedImageUrls),
  ].map(normalizeGsUrl);

  alignedMarkupUris.forEach((markupUri, index) => {
    const imageUri = imageUris[index];
    if (markupUri && imageUri && !byImage[imageUri]) {
      byImage[imageUri] = markupUri;
    }
  });

  if (Array.isArray(fields.markupImages)) {
    fields.markupImages.forEach((item, index) => {
      if (!item || typeof item !== "object") return;
      const baseUri = imageUriFromRef(item) || imageUris[index] || "";
      const markupUri = markupUriFromRef(item);
      if (baseUri && markupUri && !byImage[baseUri]) {
        byImage[baseUri] = markupUri;
      }
    });
  }

  if (Array.isArray(fields.images)) {
    fields.images.forEach((item, index) => {
      if (!item || typeof item !== "object") return;
      const baseUri = imageUriFromRef(item) || imageUris[index] || "";
      const markupUri = markupUriFromRef(item);
      if (baseUri && markupUri && !byImage[baseUri]) {
        byImage[baseUri] = markupUri;
      }
    });
  }

  return byImage;
}

function heroAndFallbackForGalleryTile(fields, galleryImageUrls) {
  const thumbnail = normalizeGsUrl(fields.thumbnailUrl?.toString().trim());
  const fullSize = galleryImageUrls[0] ?? resolvePrimaryImageUri(fields);

  if (fullSize && thumbnail && thumbnail !== fullSize) {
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

function readDocUpdatedAtMs(doc) {
  const ts = doc?.fields?.updatedAt?.timestampValue;
  if (typeof ts === "string") {
    const millis = Date.parse(ts);
    return Number.isFinite(millis) ? millis : 0;
  }
  return 0;
}

/// In-memory sort (newest [updatedAt] first). Server-side `orderBy('updatedAt')`
/// is intentionally avoided so rows missing [updatedAt] are not silently excluded.
function sortGalleryDocs(docs) {
  return [...docs].sort(
    (left, right) => readDocUpdatedAtMs(right) - readDocUpdatedAtMs(left),
  );
}

/// Reads every page from inspiration_gallery, then keeps active or legacy
/// empty-status rows. This avoids dropping older docs because of fixed limits.
async function fetchCollectionDocuments(
  projectId,
  apiKey,
  collectionId,
  { onFirstPage, fieldMasks = GALLERY_CARD_FIELD_MASKS } = {},
) {
  const docs = [];
  let pageToken = "";
  let pageSize = INITIAL_GALLERY_PAGE_SIZE;

  do {
    const pageTokenParam = pageToken ? `&pageToken=${encodeURIComponent(pageToken)}` : "";
    const endpoint =
      `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${collectionId}?pageSize=${pageSize}${pageTokenParam}${fieldMaskQuery(fieldMasks)}&key=${apiKey}`;

    const response = await fetch(endpoint);
    if (!response.ok) {
      throw new Error(`Firestore ${collectionId} fetch failed with ${response.status}`);
    }

    const payload = await response.json();
    const pageDocs = payload.documents ?? [];
    docs.push(...pageDocs);
    pageToken = payload.nextPageToken ?? "";
    if (docs.length === pageDocs.length && pageDocs.length > 0) {
      onFirstPage?.(pageDocs);
      if (pageToken) {
        await new Promise((resolve) => setTimeout(resolve, BACKGROUND_SCAN_DELAY_MS));
      }
    }
    pageSize = GALLERY_SCAN_PAGE_SIZE;
  } while (pageToken);

  return docs;
}

async function fetchSeoProjectionDocuments(projectId, apiKey, collectionId) {
  const endpoint =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:runQuery?key=${apiKey}`;
  const response = await fetch(endpoint, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      structuredQuery: {
        select: {
          fields: [
            "status",
            "productId",
            "description",
            "descriptionText",
            "descriptionHtml",
          ].map((fieldPath) => ({ fieldPath })),
        },
        from: [{ collectionId }],
      },
    }),
  });
  if (!response.ok) {
    throw new Error(`Firestore ${collectionId} SEO projection failed with ${response.status}`);
  }

  const payload = await response.json();
  return payload.map((entry) => entry.document).filter(Boolean);
}

async function fetchActiveGalleryDocuments(projectId, apiKey, onFirstPage) {
  const docs = await fetchCollectionDocuments(projectId, apiKey, "inspiration_gallery", {
    onFirstPage: (pageDocs) => {
      const activeDocs = pageDocs.filter((doc) => {
        const status = doc?.fields?.status?.stringValue;
        return isActiveForGallery({ status });
      });
      if (activeDocs.length > 0) onFirstPage?.(activeDocs);
    },
  });

  return docs.filter((doc) => {
    const status = doc?.fields?.status?.stringValue;
    return isActiveForGallery({ status });
  });
}

async function fetchActiveProductDocuments(projectId, apiKey) {
  const docs = await fetchCollectionDocuments(projectId, apiKey, "products", {
    fieldMasks: PRODUCT_CARD_FIELD_MASKS,
  });

  return docs.filter((doc) => {
    const status = doc?.fields?.status?.stringValue;
    return isActiveForGallery({ status });
  });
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
  const descriptionText = item.description ?? "";
  return {
    id: item.id,
    title: item.title,
    description: descriptionText,
    descriptionText,
    descriptionHtml: normalizeDescriptionHtml("", descriptionText),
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

function dedupeGalleryItemsByDocument(items) {
  const seen = new Set();
  return items.filter((item) => {
    const documentKey = (item.documentId ?? item.id)?.toString().trim();
    if (!documentKey || seen.has(documentKey)) return false;
    seen.add(documentKey);
    return true;
  });
}

function mapFirestoreDocument(doc, index) {
  const fields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
  );

  const galleryImageUrls = collectImageUris(fields);
  const markupImageUrlsByImage = collectMarkupUris(fields, galleryImageUrls);
  const hero = heroAndFallbackForGalleryTile(fields, galleryImageUrls);
  if (!hero.displayUri) return null;

  const rawTags = readStringList(fields.tags);
  const searchKeywords = readStringList(fields.searchKeywords);
  const storedCategoryTags = readStringList(fields.categoryTags).filter(isUserVisibleTag);
  const compatibilityDisplayTags = readStringList(fields.displayTags).filter(isUserVisibleTag);
  const visibleTags = storedCategoryTags.length
    ? storedCategoryTags
    : compatibilityDisplayTags.length
      ? compatibilityDisplayTags
      : legacyAdminSelectedTags(rawTags);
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
    ...searchKeywords,
    ...visibleTags,
    (fields.tag ?? "").toString().trim(),
    category,
    subCategory,
  ].filter(Boolean))];
  const descriptionText = firstNonEmpty([fields.descriptionText?.toString().trim(), fields.description?.toString().trim()]);

  return {
    id: doc.name?.split("/").pop() ?? `gallery-${index}`,
    documentId: doc.name?.split("/").pop() ?? `gallery-${index}`,
    title: firstNonEmpty([fields.title?.toString().trim(), `Design ${index + 1}`]),
    description: descriptionText,
    descriptionText,
    descriptionHtml: normalizeDescriptionHtml(fields.descriptionHtml, descriptionText),
    status: (fields.status ?? "").toString().trim(),
    imageUrl: hero.displayUri,
    fallbackImageUrl: hero.fallbackUri,
    galleryImageUrls,
    markupImageUrlsByImage,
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

function mapProductGalleryDocument(doc, index) {
  const fields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
  );

  const productId = doc.name?.split("/").pop() ?? `product-${index}`;
  const galleryImageUrls = collectImageUris(fields);
  const markupImageUrlsByImage = collectMarkupUris(fields, galleryImageUrls);
  const hero = heroAndFallbackForGalleryTile(fields, galleryImageUrls);
  if (!hero.displayUri) return null;

  const rawTags = readStringList(fields.tags);
  const searchKeywords = readStringList(fields.searchKeywords);
  const storedCategoryTags = readStringList(fields.categoryTags).filter(isUserVisibleTag);
  const compatibilityDisplayTags = readStringList(fields.displayTags).filter(isUserVisibleTag);
  const visibleTags = storedCategoryTags.length
    ? storedCategoryTags
    : compatibilityDisplayTags.length
      ? compatibilityDisplayTags
      : legacyAdminSelectedTags(rawTags);
  const categoryId = fields.categoryId?.toString().trim() ?? "";
  const subCategoryId = fields.subCategoryId?.toString().trim() ?? "";
  const category = fields.category?.toString().trim() ?? "";
  const subCategory = fields.subCategory?.toString().trim() ?? "";
  const categoryLabel = firstNonEmpty([category, slugToLabel(categoryId)]);
  const subCategoryLabel = firstNonEmpty([subCategory, slugToLabel(subCategoryId)]);
  const allTags = [...new Set([
    ...rawTags,
    ...searchKeywords,
    ...visibleTags,
    (fields.tag ?? "").toString().trim(),
    category,
    subCategory,
  ].filter(Boolean))];
  const descriptionText = firstNonEmpty([fields.descriptionText?.toString().trim(), fields.description?.toString().trim()]);

  return {
    id: `product-${productId}`,
    title: firstNonEmpty([fields.title?.toString().trim(), fields.name?.toString().trim(), `Product ${index + 1}`]),
    description: descriptionText,
    descriptionText,
    descriptionHtml: normalizeDescriptionHtml(fields.descriptionHtml, descriptionText),
    status: (fields.status ?? "").toString().trim(),
    imageUrl: hero.displayUri,
    fallbackImageUrl: hero.fallbackUri,
    galleryImageUrls,
    markupImageUrlsByImage,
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
      subCategoryLabel,
      categoryLabel,
      "Product",
    ]),
    productId,
    targetApps: Array.isArray(fields.targetApps) ? fields.targetApps : [],
    updatedAtMs: readTimestampMillis(fields.updatedAt),
    height: heightFromIndex(index),
  };
}

function mapProductDocument(doc, fallbackId = "") {
  const fields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
  );

  const imageUrls = collectImageUris(fields);
  const descriptionText = firstNonEmpty([fields.descriptionText?.toString().trim(), fields.description?.toString().trim()]);

  return {
    id: fallbackId || doc.name?.split("/").pop() || "",
    status: (fields.status ?? "").toString().trim(),
    description: descriptionText,
    descriptionText,
    descriptionHtml: normalizeDescriptionHtml(fields.descriptionHtml, descriptionText),
    tags: (() => {
      const categoryTags = normalizeTags(fields.categoryTags).filter(isUserVisibleTag);
      const compatibilityDisplayTags = normalizeTags(fields.displayTags).filter(isUserVisibleTag);
      return categoryTags.length
        ? categoryTags
        : compatibilityDisplayTags.length
          ? compatibilityDisplayTags
        : legacyAdminSelectedTags(fields.tags);
    })(),
    imageUrls,
    markupImageUrlsByImage: collectMarkupUris(fields, imageUrls),
  };
}

export function getFallbackInspirationGallery() {
  return FALLBACK_GALLERY.map(mapFallbackItem);
}

export function getInspirationGalleryConfig() {
  return {
    projectId: readEnv("VITE_FIREBASE_PROJECT_ID") || DEFAULT_FIREBASE_PROJECT_ID,
    apiKey: readEnv("VITE_FIREBASE_WEB_API_KEY") || DEFAULT_FIREBASE_WEB_API_KEY,
  };
}

function buildGalleryResult(galleryDocs, productDocs = [], complete = true) {
  const rawDocs = sortGalleryDocs(galleryDocs);
  const rawProductDocs = sortGalleryDocs(productDocs);

  const galleryItems = rawDocs
    .map(mapFirestoreDocument)
    .filter(Boolean)
    .filter((item) => Boolean(item.imageUrl));
  const productItems = rawProductDocs
    .map(mapProductGalleryDocument)
    .filter(Boolean)
    .filter((item) => Boolean(item.imageUrl));

  const visibleItems = dedupeGalleryItemsByDocument([
    ...galleryItems,
    ...productItems,
  ]);
  const interleaved = interleaveByCategory(
    visibleItems,
    (item) => item.categoryId?.trim() || item.categoryLabel?.trim(),
  );

  return {
    items: interleaved.length > 0 ? interleaved : getFallbackInspirationGallery(),
    source: interleaved.length > 0 ? "firebase" : "fallback",
    error: interleaved.length > 0 ? "" : "No published inspiration gallery items were returned.",
    complete,
  };
}

async function loadInspirationGallery({ onFirstPage } = {}) {
  const { projectId, apiKey } = getInspirationGalleryConfig();

  if (!projectId || !apiKey) {
    return {
      items: getFallbackInspirationGallery(),
      source: "fallback",
      error: "Missing Firebase env configuration.",
    };
  }

  const galleryDocs = await fetchActiveGalleryDocuments(projectId, apiKey, (firstPageDocs) => {
    onFirstPage?.(buildGalleryResult(firstPageDocs, [], false));
  });

  if (galleryDocs.length > 0) {
    return buildGalleryResult(galleryDocs);
  }

  // Products are a compatibility fallback only. Scanning them alongside a
  // healthy authoritative gallery competes with visible image downloads.
  const productDocs = await fetchActiveProductDocuments(projectId, apiKey).catch(() => []);
  return buildGalleryResult([], productDocs);
}

function publishGalleryResult(result) {
  cachedGalleryResult = result;
  cachedGalleryAt = Date.now();
  gallerySubscribers.forEach((subscriber) => {
    try {
      subscriber(result);
    } catch {
      // One detached consumer must not block cache publication for others.
    }
  });
  return result;
}

function preservePublishedOrder(result) {
  if (result.source !== "firebase" || cachedGalleryResult?.source !== "firebase") {
    return result;
  }

  const nextItemsById = new Map(
    result.items.map((item) => [item.documentId ?? item.id, item]),
  );
  const orderedItems = [];
  const seen = new Set();

  for (const currentItem of cachedGalleryResult.items) {
    const key = currentItem.documentId ?? currentItem.id;
    const nextItem = nextItemsById.get(key);
    if (!nextItem || seen.has(key)) continue;
    seen.add(key);
    orderedItems.push(nextItem);
  }

  for (const item of result.items) {
    const key = item.documentId ?? item.id;
    if (seen.has(key)) continue;
    seen.add(key);
    orderedItems.push(item);
  }

  return { ...result, items: orderedItems };
}

function revalidateGalleryInBackground() {
  if (galleryRefreshInFlight) return;
  galleryRefreshInFlight = loadInspirationGallery()
    .then((result) => {
      const orderedResult = preservePublishedOrder(result);
      publishGalleryResult(orderedResult);
      return orderedResult;
    })
    .catch(() => cachedGalleryResult)
    .finally(() => {
      galleryRefreshInFlight = null;
    });
}

export function subscribeInspirationGallery(subscriber) {
  gallerySubscribers.add(subscriber);
  return () => gallerySubscribers.delete(subscriber);
}

export async function fetchInspirationGallery() {
  const now = Date.now();
  if (cachedGalleryResult) {
    if (now - cachedGalleryAt >= GALLERY_REVALIDATE_INTERVAL_MS) {
      revalidateGalleryInBackground();
    }
    return cachedGalleryResult;
  }

  // Dedupe concurrent loads so a burst of callers shares one Firestore round-trip.
  if (galleryFetchInFlight) {
    return galleryFetchInFlight;
  }

  let resolveInitial;
  let rejectInitial;
  galleryFetchInFlight = new Promise((resolve, reject) => {
    resolveInitial = resolve;
    rejectInitial = reject;
  });

  let initialPublished = false;
  galleryRefreshInFlight = loadInspirationGallery({
    onFirstPage: (result) => {
      if (initialPublished) return;
      initialPublished = true;
      publishGalleryResult(result);
      resolveInitial(result);
      galleryFetchInFlight = null;
    },
  })
    .then((result) => {
      const orderedResult = preservePublishedOrder(result);
      publishGalleryResult(orderedResult);
      if (!initialPublished) resolveInitial(orderedResult);
      return orderedResult;
    })
    .catch((error) => {
      if (!initialPublished) rejectInitial(error);
      return cachedGalleryResult;
    })
    .finally(() => {
      galleryFetchInFlight = null;
      galleryRefreshInFlight = null;
    });

  return galleryFetchInFlight;
}

export async function fetchCompleteInspirationGalleryForSeo() {
  return loadInspirationGallery();
}

export async function fetchCompleteInspirationSeoCatalog() {
  const { projectId, apiKey } = getInspirationGalleryConfig();
  if (!projectId || !apiKey) {
    throw new Error("Missing Firebase configuration for inspiration SEO catalog generation.");
  }

  const [galleryDocs, gallerySeoDocs, productSeoDocs] = await Promise.all([
    fetchActiveGalleryDocuments(projectId, apiKey),
    fetchSeoProjectionDocuments(projectId, apiKey, "inspiration_gallery"),
    fetchSeoProjectionDocuments(projectId, apiKey, "products"),
  ]);
  const galleryDescriptionsById = new Map(
    gallerySeoDocs.map((doc) => {
      const fields = Object.fromEntries(
        Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
      );
      return [doc.name?.split("/").pop() ?? "", fields];
    }),
  );
  const productsById = new Map(
    productSeoDocs.map((doc) => {
      const productId = doc.name?.split("/").pop() ?? "";
      return [productId, mapProductDocument(doc, productId)];
    }),
  );
  const items = sortGalleryDocs(galleryDocs)
    .map(mapFirestoreDocument)
    .filter(Boolean)
    .filter((item) => Boolean(item.imageUrl))
    .map((item) => {
      const gallerySeo = galleryDescriptionsById.get(item.documentId ?? item.id) ?? {};
      const product = item.productId ? productsById.get(item.productId) : null;
      const description = firstNonEmpty([
        gallerySeo.descriptionText?.toString().trim(),
        gallerySeo.description?.toString().trim(),
        gallerySeo.descriptionHtml?.toString().trim(),
        product?.descriptionText,
        item.descriptionText,
        item.description,
      ]);
      return {
        ...item,
        productId: item.productId || gallerySeo.productId?.toString().trim() || "",
        description,
        descriptionText: description,
        tags: [...new Set([...(item.tags ?? []), ...(product?.tags ?? [])])],
      };
    });

  return {
    items,
    source: items.length > 0 ? "firebase" : "fallback",
  };
}

export async function fetchInspirationProductDetails(itemId) {
  const { projectId, apiKey } = getInspirationGalleryConfig();
  const fallback = getFallbackInspirationGallery().find((item) => item.id === itemId) ?? null;

  if (!projectId || !apiKey || !itemId) {
    return { item: fallback, product: null, source: "fallback" };
  }

  if (itemId.startsWith("product-")) {
    const productId = itemId.slice("product-".length);
    const productEndpoint =
      `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/products/${productId}?key=${apiKey}`;
    const productResponse = await fetch(productEndpoint);
    if (!productResponse.ok) {
      return { item: fallback, product: null, source: "fallback" };
    }

    const productDoc = await productResponse.json();
    const item = mapProductGalleryDocument(productDoc, 0);
    const product = mapProductDocument(productDoc, productId);
    return { item, product, source: "firebase" };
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
    !item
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
