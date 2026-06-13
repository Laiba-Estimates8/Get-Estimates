import { INSPIRATION_GALLERY as FALLBACK_GALLERY } from "../data/furnitureDemo";

function readEnv(name) {
  return import.meta.env?.[name]?.toString().trim() ?? "";
}

function slugToLabel(value) {
  if (!value) return "";

  return value
    .replace(/[_-]+/g, " ")
    .replace(/\b\w/g, (match) => match.toUpperCase());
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
    .filter((tag) => !tag.includes(":"));
}

function mapFallbackItem(item) {
  return {
    id: item.id,
    title: item.title,
    description: item.description,
    image: item.image,
    galleryImageUrls: [item.image],
    categoryId: item.categoryId,
    categoryLabel: item.categoryLabel,
    subCategoryId: "",
    subCategoryLabel: "",
    tags: item.tags,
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

  const galleryImages = [
    ...(Array.isArray(fields.imageUrls) ? fields.imageUrls : []),
    ...(Array.isArray(fields.images) ? fields.images : []),
  ]
    .map((value) => normalizeGsUrl(value?.toString().trim()))
    .filter(Boolean);

  const image = firstNonEmpty([
    normalizeGsUrl(fields.thumbnailUrl?.toString().trim()),
    normalizeGsUrl(fields.imageUrl?.toString().trim()),
    ...galleryImages,
  ]);

  if (!image) return null;

  const tags = normalizeTags(fields.tags);
  const categoryId = fields.categoryId?.toString().trim() ?? "";
  const subCategoryId = fields.subCategoryId?.toString().trim() ?? "";
  const categoryLabel = firstNonEmpty([
    fields.category?.toString().trim(),
    slugToLabel(categoryId),
  ]);
  const subCategoryLabel = firstNonEmpty([
    fields.subCategory?.toString().trim(),
    slugToLabel(subCategoryId),
  ]);

  return {
    id: doc.name?.split("/").pop() ?? `gallery-${index}`,
    title: firstNonEmpty([fields.title?.toString().trim(), `Design ${index + 1}`]),
    description: fields.description?.toString().trim() ?? "",
    image,
    galleryImageUrls: galleryImages.length > 0 ? galleryImages : [image],
    categoryId,
    categoryLabel,
    subCategoryId,
    subCategoryLabel,
    tags,
    primaryTag: firstNonEmpty([tags[0], subCategoryLabel, categoryLabel, "Design"]),
    productId: fields.productId?.toString().trim() ?? "",
    targetApps: Array.isArray(fields.targetApps) ? fields.targetApps : [],
    height: heightFromIndex(index),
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

export async function fetchInspirationGallery() {
  const { projectId, apiKey } = getInspirationGalleryConfig();

  if (!projectId || !apiKey) {
    return {
      items: getFallbackInspirationGallery(),
      source: "fallback",
      error: "Missing Firebase env configuration.",
    };
  }

  const endpoint =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/inspiration_gallery?pageSize=100&key=${apiKey}`;

  const response = await fetch(endpoint);
  if (!response.ok) {
    throw new Error(`Firestore request failed with ${response.status}`);
  }

  const payload = await response.json();
  const items = (payload.documents ?? [])
    .map(mapFirestoreDocument)
    .filter(Boolean)
    .filter((item) => item.targetApps.length === 0 || item.targetApps.includes("homeowner"));

  return {
    items: items.length > 0 ? items : getFallbackInspirationGallery(),
    source: items.length > 0 ? "firebase" : "fallback",
    error: items.length > 0 ? "" : "No published inspiration gallery items were returned.",
  };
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
  if (!item) {
    return { item: null, product: null, source: "firebase" };
  }

  let product = null;
  if (item.productId) {
    const productEndpoint =
      `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/products/${item.productId}?key=${apiKey}`;
    const productResponse = await fetch(productEndpoint);
    if (productResponse.ok) {
      const productDoc = await productResponse.json();
      const fields = Object.fromEntries(
        Object.entries(productDoc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
      );

      product = {
        id: item.productId,
        price: typeof fields.price === "number" ? fields.price : null,
        materialPricePerSqft:
          typeof fields.materialPricePerSqft === "number" ? fields.materialPricePerSqft : null,
        description: fields.description?.toString().trim() ?? "",
        tags: normalizeTags(fields.tags),
        imageUrls: [
          ...(Array.isArray(fields.imageUrls) ? fields.imageUrls : []),
          ...(Array.isArray(fields.images) ? fields.images : []),
        ]
          .map((value) => normalizeGsUrl(value?.toString().trim()))
          .filter(Boolean),
      };
    }
  }

  return { item, product, source: "firebase" };
}
