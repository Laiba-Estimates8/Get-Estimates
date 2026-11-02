import { access, readFile } from "node:fs/promises";
import path from "node:path";
import { INDEXABLE_PAGE_SEO, SEO_SITE } from "../src/data/seoMetadata.js";
import { getSocialImageProperties, SOCIAL_IMAGE_PROPERTIES } from "../src/lib/socialPreview.js";

const DIST_DIR = path.resolve("dist");
const SEO_CACHE_PATH = path.resolve("node_modules", ".cache", "getestimates", "inspiration-seo-manifest.json");
const errors = [];
const warnings = [];
const titleOwners = new Map();
const descriptionOwners = new Map();
const pathOwners = new Set();
const primaryKeywordOwners = new Map();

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

function auditSocialPreview(html, page) {
  const escape = (value) => String(value).replace(/&/g, "&amp;").replace(/"/g, "&quot;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
  const image = new URL(page.image || page.fallbackImage || "/home-furnishing.jpg", SEO_SITE.url).href;
  const imageProperties = getSocialImageProperties(image);
  const expected = {
    "og:title": page.title,
    "og:description": page.description,
    "og:type": page.type === "article" ? "article" : "website",
    "og:url": canonicalUrl(page.path),
    "og:image": image,
    ...imageProperties,
    "twitter:card": "summary_large_image",
    "twitter:title": page.title,
    "twitter:description": page.description,
    "twitter:image": image,
  };
  const head = html.slice(0, html.indexOf("</head>"));
  Object.entries(expected).forEach(([key, value]) => {
    const attribute = key.startsWith("og:") ? "property" : "name";
    const tags = [...head.matchAll(new RegExp(`<meta ${attribute}="${key}" content="([^"]*)"\\s*\\/>`, "g"))];
    if (tags.length !== 1 || tags[0][1] !== escape(value)) {
      errors.push(`${page.path} must contain exactly one matching ${key} tag in the initial HTML head`);
    }
  });
  SOCIAL_IMAGE_PROPERTIES.filter((key) => !imageProperties[key]).forEach((key) => {
    if (head.includes(`property="${key}"`)) errors.push(`${page.path} contains stale ${key} metadata`);
  });
}

for (const page of INDEXABLE_PAGE_SEO) {
  if (pathOwners.has(page.path)) {
    errors.push(`Indexable route is duplicated: ${page.path}`);
  }
  pathOwners.add(page.path);
  recordUnique(titleOwners, page.title, page.path, "Title");
  recordUnique(descriptionOwners, page.description, page.path, "Description");
  if (page.primaryKeyword) {
    recordUnique(primaryKeywordOwners, page.primaryKeyword.toLowerCase(), page.path, "Primary keyword");
  }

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
  auditSocialPreview(html, page);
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

  if (page.heading && !html.includes(`<h1>${page.heading.replace(/&/g, "&amp;")}</h1>`)) {
    errors.push(`${page.path} is missing its crawler-visible H1.`);
  }
  if (page.faqItems?.length) {
    if (!html.includes('"@type":"FAQPage"')) {
      errors.push(`${page.path} is missing FAQPage structured data.`);
    }
    page.faqItems.forEach(([question]) => {
      if (!html.includes(question.replace(/&/g, "&amp;"))) {
        errors.push(`${page.path} is missing crawler-visible FAQ content: ${question}`);
      }
    });
  }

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
  if (structuredDataBlocks.length !== 1) {
    errors.push(`${page.path} has ${structuredDataBlocks.length} static JSON-LD blocks; expected exactly 1`);
  }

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

let detailRoutes = [];
try {
  const manifest = JSON.parse(await readFile(SEO_CACHE_PATH, "utf8"));
  detailRoutes = Array.isArray(manifest.routes) ? manifest.routes : [];
} catch (error) {
  errors.push(`Missing or invalid live inspiration SEO manifest: ${error.message}`);
}

if (detailRoutes.length === 0) {
  errors.push("No live inspiration detail routes were generated.");
}

const detailTitles = new Map();
const detailDescriptions = new Map();
for (const route of detailRoutes) {
  if (!route.path?.startsWith("/inspiration-gallery/details/") || route.path === "/inspiration-gallery/details/") {
    errors.push(`Invalid inspiration detail path: ${route.path}`);
    continue;
  }

  recordUnique(detailTitles, route.title, route.path, "Inspiration detail title");
  recordUnique(detailDescriptions, route.description, route.path, "Inspiration detail description");

  if (/\*\*|<[^>]+>/.test(route.description)) {
    errors.push(`${route.path} contains markup in its meta description`);
  }
  if (route.title.length < 25 || route.title.length > 65) {
    warnings.push(`${route.path} title length is ${route.title.length} characters`);
  }
  if (route.description.length < 80 || route.description.length > 165) {
    warnings.push(`${route.path} description length is ${route.description.length} characters`);
  }

  const htmlPath = snapshotPath(route.path);
  try {
    await access(htmlPath);
  } catch {
    errors.push(`Missing inspiration detail snapshot: ${htmlPath}`);
    continue;
  }

  const html = await readFile(htmlPath, "utf8");
  auditSocialPreview(html, route);
  const expected = [
    `<title>${route.title.replace(/&/g, "&amp;")}</title>`,
    `content="${route.description.replace(/&/g, "&amp;")}"`,
    `rel="canonical" href="${canonicalUrl(route.path)}"`,
    `<meta name="robots" content="${route.indexable ? "index,follow" : "noindex,follow"}`,
    '<script type="application/ld+json"',
    `<h1>${route.name.replace(/&/g, "&amp;")}</h1>`,
  ];
  expected.forEach((fragment) => {
    if (!html.includes(fragment)) {
      errors.push(`${route.path} is missing expected detail SEO output: ${fragment}`);
    }
  });

  const detailStructuredDataBlocks = [...html.matchAll(
    /<script[^>]+type="application\/ld\+json"[^>]*>([\s\S]*?)<\/script>/g,
  )];
  if (detailStructuredDataBlocks.length !== 1) {
    errors.push(
      `${route.path} has ${detailStructuredDataBlocks.length} static JSON-LD blocks; expected exactly 1`,
    );
  }

  const isInSitemap = sitemap.includes(`<loc>${canonicalUrl(route.path)}</loc>`);
  if (route.indexable && !isInSitemap) {
    errors.push(`Sitemap is missing inspiration detail route ${route.path}`);
  }
  if (!route.indexable && isInSitemap) {
    errors.push(`Noindex inspiration detail route is present in the sitemap: ${route.path}`);
  }
}

const sitemapLocations = [...sitemap.matchAll(/<loc>([^<]+)<\/loc>/g)].map((match) => match[1]);
const uniqueSitemapLocations = new Set(sitemapLocations);
const expectedSitemapCount = INDEXABLE_PAGE_SEO.length + detailRoutes.filter((route) => route.indexable).length;
if (uniqueSitemapLocations.size !== sitemapLocations.length) {
  errors.push(`Sitemap contains ${sitemapLocations.length - uniqueSitemapLocations.size} duplicate URL(s).`);
}
if (sitemapLocations.length !== expectedSitemapCount) {
  errors.push(
    `Sitemap contains ${sitemapLocations.length} URLs; expected ${expectedSitemapCount} indexable routes.`,
  );
}

const gallerySource = await readFile(
  path.resolve("src", "components", "inspiration", "InspirationGalleryPage.jsx"),
  "utf8",
);
if (!gallerySource.includes("<a") || !gallerySource.includes("buildInspirationDetailPath")) {
  errors.push("Gallery cards are not implemented as crawlable detail anchors.");
}
if (/className="inspiration-page__card-media"[\s\S]{0,200}alt=""/.test(gallerySource)) {
  errors.push("Gallery design images still have empty alt text.");
}

if (errors.length > 0) {
  console.error(`SEO audit failed with ${errors.length} error(s):`);
  errors.forEach((error) => console.error(`- ${error}`));
  process.exitCode = 1;
} else {
  console.log(
    `SEO audit passed for ${INDEXABLE_PAGE_SEO.length} static routes and ` +
      `${detailRoutes.filter((route) => route.indexable).length} indexable inspiration details ` +
      `(${detailRoutes.length} detail snapshots checked).`,
  );
}

if (warnings.length > 0) {
  console.warn(`SEO audit produced ${warnings.length} advisory warning(s):`);
  warnings.forEach((warning) => console.warn(`- ${warning}`));
}
