import assert from "node:assert/strict";
import test from "node:test";
import sharp from "sharp";
import {carouselSourcePath, carouselSourceCandidates, resizeCarouselThumbnail} from "../carousel_thumbnail";

test("carousel reads only catalog source paths in its own bucket", () => {
  assert.equal(carouselSourcePath("product_drafts/id/photo.webp"), "product_drafts/id/photo.webp");
  for (const value of ["https://attacker.test/image", "gs://other-bucket/products/photo.jpg",
    "fabricators/licenses/user/file.jpg", "product_drafts/../secret.jpg",
    "product_drafts/id/thumbnails/photo_400x400.webp"]) {
    assert.equal(carouselSourcePath(value), "");
  }
  assert.deepEqual(carouselSourceCandidates({storagePath: "products/id/original.jpg",
    thumbnailUrl: "products/id/thumbnails/original_400x400.webp"}), ["products/id/original.jpg"]);
});

test("carousel output is WebP at most 400 pixels without original metadata", async () => {
  for (const [width, height] of [[1200, 800], [800, 1200], [120, 80]]) {
    const bytes = await sharp({create: {width, height, channels: 3, background: "green"}}).png().toBuffer();
    const output = await resizeCarouselThumbnail(bytes);
    const metadata = await sharp(output.data).metadata();
    assert.equal(metadata.format, "webp");
    assert.ok(output.width <= 400 && output.height <= 400);
    assert.ok(Math.abs(output.width / output.height - width / height) < 0.01);
    assert.equal(metadata.exif, undefined);
  }
});
