import { writeFile } from "node:fs/promises";
import path from "node:path";
import { INDEXABLE_PAGE_SEO, SEO_SITE } from "../src/data/seoMetadata.js";

const PUBLIC_DIR = path.resolve("public");
const LAST_UPDATED = "2026-07-14";

function escapeXml(value) {
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");
}

function absoluteUrl(value = "/") {
  if (/^https?:\/\//i.test(value)) return value;
  return `${SEO_SITE.url}${value.startsWith("/") ? value : `/${value}`}`;
}

const sitemapEntries = INDEXABLE_PAGE_SEO.map((page) => {
  const image = page.image
    ? `
    <image:image>
      <image:loc>${escapeXml(absoluteUrl(page.image))}</image:loc>
      <image:title>${escapeXml(page.title.split(" | ")[0])}</image:title>
    </image:image>`
    : "";

  return `  <url>
    <loc>${escapeXml(absoluteUrl(page.path))}</loc>
    <lastmod>${page.lastmod ?? LAST_UPDATED}</lastmod>
    <changefreq>${page.changefreq ?? "weekly"}</changefreq>
    <priority>${page.priority ?? "0.7"}</priority>${image}
  </url>`;
}).join("\n");

const sitemap = `<?xml version="1.0" encoding="UTF-8"?>
<urlset
  xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"
  xmlns:image="http://www.google.com/schemas/sitemap-image/1.1"
>
${sitemapEntries}
</urlset>
`;

const robots = `User-agent: *
Allow: /
Disallow: /qr-portal/
Disallow: /api/

Sitemap: ${SEO_SITE.url}/sitemap.xml
`;

await Promise.all([
  writeFile(path.join(PUBLIC_DIR, "sitemap.xml"), sitemap),
  writeFile(path.join(PUBLIC_DIR, "robots.txt"), robots),
]);

console.log(`Generated sitemap and robots directives for ${INDEXABLE_PAGE_SEO.length} indexable routes.`);
