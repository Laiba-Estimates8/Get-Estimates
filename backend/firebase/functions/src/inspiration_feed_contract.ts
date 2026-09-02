export type InspirationFeedSurface =
  | "homeowner_carousel"
  | "fabricator_carousel"
  | "designer_carousel";

type FeedRecord = Record<string, unknown>;

const STORAGE_BUCKET = "get-estimates-pk.firebasestorage.app";

function storageUri(path: unknown): string {
  const value = String(path ?? "").trim().replace(/^\/+/, "");
  return value ? `gs://${STORAGE_BUCKET}/${value}` : "";
}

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
  const previewImageUrl = String(data.previewImageUrl ?? "").trim();
  const thumbnailUrl = String(data.thumbnailUrl ?? "").trim();
  const tileThumbnailUri = storageUri(data.thumbnailStoragePath) || thumbnailUrl;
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
    thumbnailUrl: previewImageUrl || thumbnailUrl,
    tileThumbnailUrl: tileThumbnailUri,
    thumbnailStoragePath: previewImageUrl ? data.previewStoragePath : data.thumbnailStoragePath,
    previewImageUrl: previewImageUrl || thumbnailUrl,
    previewStoragePath: data.previewStoragePath,
    fallbackImageUrl: data.fallbackImageUrl,
    contentVersion: data.contentVersion,
    previewWidth: data.previewWidth,
    previewHeight: data.previewHeight,
    aspectRatio: data.aspectRatio,
    updatedAt: data.updatedAt,
  };
}
