import { access, readFile } from "node:fs/promises";
import path from "node:path";
import { INDEXABLE_PAGE_SEO, SEO_SITE } from "../src/data/seoMetadata.js";

const DIST_DIR = path.resolve("dist");
const errors = [];
const warnings = [];
const titleOwners = new Map();
const descriptionOwners = new Map();
const pathOwners = new Set();

function snapshotPath(routePath) {
  if (routePath === "/") return path.join(DIST_DIR, "index.html");
  return path.join(DIST_DIR, routePath.replace(/^\//, ""), "index.html");
}

function canonicalUrl(routePath) {
  return `${SEO_SITE.url}${routePath}`;
}

function recordUnique(map, value, routePath, field) {
  if (map.has(value)) {
    errors.push(`${field} is duplicated by ${map.get(value)} and ${routePath}`);
    return;
  }
  map.set(value, routePath);
}

for (const page of INDEXABLE_PAGE_SEO) {
  if (pathOwners.has(page.path)) {
    errors.push(`Indexable route is duplicated: ${page.path}`);
  }
  pathOwners.add(page.path);
  recordUnique(titleOwners, page.title, page.path, "Title");
  recordUnique(descriptionOwners, page.description, page.path, "Description");

  if (page.title.length < 25 || page.title.length > 65) {
    warnings.push(`${page.path} title length is ${page.title.length} characters`);
  }
  if (page.description.length < 110 || page.description.length > 165) {
    warnings.push(`${page.path} description length is ${page.description.length} characters`);
  }

  const htmlPath = snapshotPath(page.path);
  try {
    await access(htmlPath);
  } catch {
    errors.push(`Missing crawler snapshot: ${htmlPath}`);
    continue;
  }

  const html = await readFile(htmlPath, "utf8");
  const requiredFragments = [
    `<title>${page.title.replace(/&/g, "&amp;")}</title>`,
    `content="${page.description.replace(/&/g, "&amp;")}"`,
    `rel="canonical" href="${canonicalUrl(page.path)}"`,
    'max-image-preview:large',
    'application/ld+json',
  ];

  requiredFragments.forEach((fragment) => {
    if (!html.includes(fragment)) {
      errors.push(`${page.path} is missing expected SEO output: ${fragment}`);
    }
  });

  if (html.includes('name="keywords"')) {
    errors.push(`${page.path} still contains the ignored meta keywords tag`);
  }

  const structuredDataBlocks = [...html.matchAll(
    /<script[^>]+type="application\/ld\+json"[^>]*>([\s\S]*?)<\/script>/g,
  )];
  if (structuredDataBlocks.length === 0) {
    errors.push(`${page.path} has no JSON-LD structured data`);
  }
  structuredDataBlocks.forEach((match) => {
    try {
      JSON.parse(match[1]);
    } catch (error) {
      errors.push(`${page.path} has invalid JSON-LD: ${error.message}`);
    }
  });

  if (page.image) {
    try {
      await access(path.join(DIST_DIR, page.image.replace(/^\//, "")));
    } catch {
      errors.push(`${page.path} references a missing share image: ${page.image}`);
    }
  }
}

const sitemap = await readFile(path.join(DIST_DIR, "sitemap.xml"), "utf8");
INDEXABLE_PAGE_SEO.forEach((page) => {
  if (!sitemap.includes(`<loc>${canonicalUrl(page.path)}</loc>`)) {
    errors.push(`Sitemap is missing ${page.path}`);
  }
});

if (errors.length > 0) {
  console.error(`SEO audit failed with ${errors.length} error(s):`);
  errors.forEach((error) => console.error(`- ${error}`));
  process.exitCode = 1;
} else {
  console.log(`SEO audit passed for ${INDEXABLE_PAGE_SEO.length} indexable routes.`);
}

if (warnings.length > 0) {
  console.warn(`SEO audit produced ${warnings.length} advisory warning(s):`);
  warnings.forEach((warning) => console.warn(`- ${warning}`));
}
