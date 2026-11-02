import { SEO_SITE } from "../data/seoMetadata.js";

// Measured public assets only. Unknown gallery images must not inherit these sizes.
const LOCAL_IMAGE_SIZES = {
  "/home-architecture.jpg": [1586, 992],
  "/home-ceilings.jpg": [1570, 1001],
  "/home-doors-gate.jpg": [1568, 1003],
  "/home-furnishing.jpg": [1568, 1003],
  "/home-marble-tiles.jpg": [1570, 1002],
  "/home-railings-grills.jpg": [1570, 1001],
  "/home-space-designer.jpg": [1570, 1001],
  "/home-wardrobe-panels.jpg": [1570, 1001],
  "/home-windows.jpg": [1586, 992],
  "/services/frontelevation1.jpg": [1254, 1254],
  "/services/frontelevation2.jpg": [1254, 1254],
  "/services/frontelevation3.jpg": [1254, 1254],
  "/services/frontelevation4.jpg": [1254, 1254],
  "/services/frontelevation5.jpg": [1254, 1254],
  "/services/pakistan-front-elevation.jpg": [1536, 1024],
  "/services/ultra-modern-straight-elevation.jpg": [1536, 1024],
};

export const SOCIAL_IMAGE_PROPERTIES = [
  "og:image:secure_url", "og:image:type", "og:image:width", "og:image:height",
];

export function getSocialImageProperties(imageUrl) {
  const url = new URL(imageUrl, SEO_SITE.url);
  const properties = {};
  if (url.protocol === "https:") properties["og:image:secure_url"] = url.href;
  const size = url.origin === SEO_SITE.url && LOCAL_IMAGE_SIZES[url.pathname];
  if (size) {
    properties["og:image:type"] = "image/jpeg";
    properties["og:image:width"] = String(size[0]);
    properties["og:image:height"] = String(size[1]);
  }
  return properties;
}
