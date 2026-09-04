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
  const path = String(thumbnail.storagePath ?? "");
  const url = String(thumbnail.url ?? "");
  const ready = data.carouselThumbnailReady === true &&
    /^carousel_thumbnails\/v1\/[a-f0-9]{64}\.webp$/.test(path) &&
    url.startsWith("https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/" + encodeURIComponent(path) + "?");
  const thumbnailUrl = ready ? url : "";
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
    thumbnailUrl,
    tileThumbnailUrl: thumbnailUrl,
    thumbnailStoragePath: ready ? path : "",
    previewImageUrl: thumbnailUrl,
    previewStoragePath: ready ? path : "",
    fallbackImageUrl: "",
    contentVersion: thumbnail.contentVersion,
    previewWidth: thumbnail.width,
    previewHeight: thumbnail.height,
    aspectRatio: Number(thumbnail.width) / Number(thumbnail.height) || 1,
    updatedAt: data.updatedAt,
  };
}
