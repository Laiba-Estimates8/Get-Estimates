import assert from "node:assert/strict";
import test from "node:test";

import {
  inspirationFeedVisibility,
  inspirationFeedVisibilityField,
  lightweightInspirationFeedDto,
} from "../inspiration_feed_contract";
import {parseInspirationDerivativePath} from "../inspiration_media_contract";

test("role policies remain explicit for Homeowner, Fabricator, and Designer", () => {
  assert.deepEqual(inspirationFeedVisibility(["homeowner"]), {
    visibleToHomeowner: true,
    visibleToFabricator: true,
    visibleToDesigner: true,
  });
  assert.deepEqual(inspirationFeedVisibility(["fabricator"]), {
    visibleToHomeowner: false,
    visibleToFabricator: true,
    visibleToDesigner: true,
  });
  assert.deepEqual(inspirationFeedVisibility(["designer"]), {
    visibleToHomeowner: false,
    visibleToFabricator: false,
    visibleToDesigner: true,
  });
  assert.equal(inspirationFeedVisibilityField("homeowner_carousel"), "visibleToHomeowner");
  assert.equal(inspirationFeedVisibilityField("fabricator_carousel"), "visibleToFabricator");
  assert.equal(inspirationFeedVisibilityField("designer_carousel"), "visibleToDesigner");
});

test("carousel DTO exposes only a verified thumbnail, never the original or preview", () => {
  const path = `carousel_thumbnails/v1/${"a".repeat(64)}.webp`;
  const url = `https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/${encodeURIComponent(path)}?alt=media&token=test`;
  const dto = lightweightInspirationFeedDto("feed-1", {
    sourceKind: "gallery",
    carouselThumbnailReady: true,
    carouselThumbnail: {url, storagePath: path, width: 400, height: 267},
    sourceId: "design-1",
    title: "Modern Gate",
    categoryId: "main_gate",
    thumbnailUrl: "https://cdn.example/tile.webp",
    thumbnailStoragePath: "media/tile.webp",
    previewImageUrl: "https://cdn.example/preview.webp",
    previewStoragePath: "gallery/preview.webp",
    fallbackImageUrl: "https://cdn.example/original.jpg",
    description: "A deliberately large description that must stay server-side.",
    galleryImageUrls: ["one", "two"],
    searchText: "private feed index terms",
    allTags: ["internal"],
  });

  assert.equal(dto.thumbnailUrl, url);
  assert.equal(dto.tileThumbnailUrl, url);
  assert.equal(dto.previewImageUrl, url);
  assert.equal(dto.thumbnailStoragePath, path);
  assert.equal(dto.fallbackImageUrl, "");
  assert.equal("description" in dto, false);
  assert.equal("galleryImageUrls" in dto, false);
  assert.equal("searchText" in dto, false);
  assert.equal("allTags" in dto, false);
});

test("unverified and forged carousel records cannot expose originals", () => {
  for (const ready of [true, false]) {
    const dto = lightweightInspirationFeedDto("bad", {
      carouselThumbnailReady: ready,
      carouselThumbnail: {url: "https://example.com/original.jpg", storagePath: "product_drafts/original.jpg"},
      thumbnailUrl: "https://example.com/original.jpg",
      previewImageUrl: "https://example.com/original.jpg",
    });
    assert.equal(dto.thumbnailUrl, "");
    assert.equal(dto.fallbackImageUrl, "");
  }
});

test("thumbnail and carousel WebP derivatives map to the same original", () => {
  assert.deepEqual(
    parseInspirationDerivativePath(
      "products/gates/p1/gallery/thumbnails/0_hero_400x400.webp",
    ),
    {
      originalDir: "products/gates/p1/gallery",
      originalStem: "0_hero",
      size: "400x400",
      mimeType: "image/webp",
    },
  );
  assert.equal(
    parseInspirationDerivativePath(
      "products/gates/p1/gallery/thumbnails/0_hero_960x640.webp",
    )?.size,
    "960x640",
  );
  assert.equal(
    parseInspirationDerivativePath("products/gates/p1/gallery/0_hero.jpg"),
    null,
  );
});
