export type InspirationFeedSurface =
  | "homeowner_carousel"
  | "fabricator_carousel"
  | "designer_carousel";

type FeedRecord = Record<string, unknown>;

function normalized(value: unknown): string {
  return String(value ?? "").trim().toLowerCase().replace(/&/g, "and")
    .replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "");
}

export function inspirationFeedVisibility(targetApps: unknown): {
  visibleToHomeowner: boolean;
  visibleToFabricator: boolean;
  visibleToDesigner: boolean;
} {
  const targets = Array.isArray(targetApps) ?
    [...new Set(targetApps.map(normalized).filter(Boolean))] : [];
  return {
    visibleToHomeowner: targets.length === 0 || targets.includes("homeowner"),
    visibleToFabricator: targets.length === 0 ||
      targets.includes("fabricator") || targets.includes("homeowner"),
    visibleToDesigner: targets.length === 0 ||
      targets.includes("designer") || targets.includes("architect") ||
      targets.includes("fabricator") || targets.includes("homeowner"),
  };
}

export function inspirationFeedVisibilityField(
  surface: InspirationFeedSurface,
): "visibleToHomeowner" | "visibleToFabricator" | "visibleToDesigner" {
  if (surface === "homeowner_carousel") return "visibleToHomeowner";
  if (surface === "designer_carousel") return "visibleToDesigner";
  return "visibleToFabricator";
}

export function lightweightInspirationFeedDto(
  id: string,
  data: FeedRecord,
): FeedRecord {
  const thumbnail = (data.carouselThumbnail ?? {}) as FeedRecord;
  const thumbnailUrl = String(thumbnail.url ?? "").trim();
  const storagePath = String(thumbnail.storagePath ?? "");
  let validUrl = false;
  try {
    const url = new URL(thumbnailUrl);
    validUrl = url.protocol === "https:" && url.hostname === "firebasestorage.googleapis.com" &&
      decodeURIComponent(url.pathname) === `/v0/b/get-estimates-pk.firebasestorage.app/o/${storagePath}` &&
      url.searchParams.get("alt") === "media";
  } catch (_) { /* Reject malformed or non-carousel URLs. */ }
  const valid = data.carouselThumbnailReady === true && validUrl &&
    /^carousel_thumbnails\/v1\/[a-f0-9]{64}\.webp$/.test(storagePath) &&
    Number(thumbnail.width) > 0 && Number(thumbnail.width) <= 400 &&
    Number(thumbnail.height) > 0 && Number(thumbnail.height) <= 400;
  const imageUrl = valid ? thumbnailUrl : "";
  return {
    id,
    sourceKind: data.sourceKind,
    sourceId: data.sourceId,
    productId: data.productId,
    title: data.title,
    category: data.category,
    categoryId: data.categoryId,
    subCategory: data.subCategory,
    subCategoryId: data.subCategoryId,
    thumbnailUrl: imageUrl,
    tileThumbnailUrl: imageUrl,
    thumbnailStoragePath: valid ? storagePath : "",
    previewImageUrl: imageUrl,
    previewStoragePath: valid ? storagePath : "",
    fallbackImageUrl: "",
    contentVersion: valid ? thumbnail.contentVersion : "",
    previewWidth: valid ? thumbnail.width : 0,
    previewHeight: valid ? thumbnail.height : 0,
    aspectRatio: valid ? Number(thumbnail.width) / Number(thumbnail.height) : 1,
    updatedAt: data.updatedAt,
  };
}
