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

test("carousel DTO prefers the optimized preview and stays lightweight", () => {
  const dto = lightweightInspirationFeedDto("feed-1", {
    sourceKind: "gallery",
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

  assert.equal(dto.thumbnailUrl, "https://cdn.example/preview.webp");
  assert.equal(
    dto.tileThumbnailUrl,
    "gs://get-estimates-pk.firebasestorage.app/media/tile.webp",
  );
  assert.equal("description" in dto, false);
  assert.equal("galleryImageUrls" in dto, false);
  assert.equal("searchText" in dto, false);
  assert.equal("allTags" in dto, false);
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
