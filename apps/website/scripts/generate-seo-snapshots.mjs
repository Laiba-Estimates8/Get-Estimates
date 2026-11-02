import { mkdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import {
  GALLERY_ROUTE_SEO,
  HOME_SEO,
  SEO_SITE,
  STATIC_PAGE_SEO,
} from "../src/data/seoMetadata.js";
import { fetchCompleteInspirationSeoCatalog } from "../src/lib/inspirationGalleryApi.js";
import { buildInspirationDetailPath } from "../src/lib/inspirationRoutes.js";
import { getInspirationDescriptionOverride } from "../src/data/inspirationSeoOverrides.js";
import { getSocialImageProperties, SOCIAL_IMAGE_PROPERTIES } from "../src/lib/socialPreview.js";
import {
  buildInspirationDetailSeoDescription,
  buildInspirationDetailSeoTitle,
  isIndexableInspirationDescription,
  plainSeoText,
} from "../src/lib/seoText.js";

const SITE_URL = SEO_SITE.url;
const DIST_DIR = path.resolve("dist");
const BASE_HTML_PATH = path.join(DIST_DIR, "index.html");
const DEFAULT_IMAGE = "/home-furnishing.jpg";
const SEO_CACHE_PATH = path.resolve("node_modules", ".cache", "getestimates", "inspiration-seo-manifest.json");

function routeStructuredData(route) {
  const pageType = route.path === "/blog/"
    ? "Blog"
    : route.path.startsWith("/inspiration-gallery/")
      ? "CollectionPage"
      : route.path === "/faqs/"
        ? "FAQPage"
        : "WebPage";
  const breadcrumbs = [["Home", "/"]];

  if (route.path.startsWith("/inspiration-gallery/")) {
    breadcrumbs.push(["Inspiration Gallery", "/inspiration-gallery/"]);
    if (route.path !== "/inspiration-gallery/") {
      if (route.parentLabel) {
        const parent = GALLERY_ROUTE_SEO.find(
          (entry) => entry.categoryId === route.categoryId && !entry.subcategoryId,
        );
        breadcrumbs.push([route.parentLabel, parent?.path ?? "/inspiration-gallery/"]);
      }
      breadcrumbs.push([route.label, route.path]);
    }
  } else if (route.path !== "/") {
    breadcrumbs.push([route.title.split(" |")[0], route.path]);
  }

  const structuredData = [
    webPageSchema({ ...route, type: pageType }),
    breadcrumbSchema(breadcrumbs),
  ];

  if (route.faqItems?.length) {
    structuredData.push({
      "@context": "https://schema.org",
      "@type": "FAQPage",
      mainEntity: route.faqItems.map(([question, answer]) => ({
        "@type": "Question",
        name: question,
        acceptedAnswer: {
          "@type": "Answer",
          text: answer,
        },
      })),
    });
  }

  return structuredData;
}

function buildRouteFallbackBody(route) {
  if (!route.heading || !route.intro) return route.fallbackBodyHtml;

  const factors = (route.estimateFactors ?? [])
    .map((factor) => `<li>${escapeAttr(factor)}</li>`)
    .join("");
  const faqs = (route.faqItems ?? [])
    .map(([question, answer]) => `<section><h2>${escapeAttr(question)}</h2><p>${escapeAttr(answer)}</p></section>`)
    .join("");
  const relatedLinks = (route.relatedLinks ?? [])
    .map(([label, href]) => `<li><a href="${escapeAttr(href)}">${escapeAttr(label)}</a></li>`)
    .join("");

  return [
    '<main class="inspiration-route-seo-fallback">',
    '  <nav aria-label="Breadcrumb"><a href="/">Home</a> / <a href="/inspiration-gallery/">Inspiration Gallery</a></nav>',
    `  <article><h1>${escapeAttr(route.heading)}</h1><p>${escapeAttr(route.intro)}</p>`,
    `  <h2>${escapeAttr(route.guideTitle ?? "Estimate planning guide")}</h2><ul>${factors}</ul>`,
    faqs,
    relatedLinks ? `  <h2>Related estimate guides</h2><ul>${relatedLinks}</ul>` : "",
    "  </article>",
    "</main>",
  ].join("\n");
}

const routes = [
  ...Object.values(STATIC_PAGE_SEO),
  ...GALLERY_ROUTE_SEO,
].map((route) => ({
  ...route,
  image: route.image || route.fallbackImage || DEFAULT_IMAGE,
  structuredData: routeStructuredData(route),
  fallbackBodyHtml: buildRouteFallbackBody(route),
}));

function absoluteUrl(value = "/") {
  if (/^https?:\/\//i.test(value)) return value;
  return `${SITE_URL}${value.startsWith("/") ? value : `/${value}`}`;
}

function escapeAttr(value) {
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/"/g, "&quot;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;");
}

function escapeXml(value) {
  return escapeAttr(value).replace(/'/g, "&apos;");
}

function webPageSchema({ type = "WebPage", path: routePath, title, description, image }) {
  return {
    "@context": "https://schema.org",
    "@type": type,
    name: title,
    description,
    url: absoluteUrl(routePath),
    image: absoluteUrl(image),
    primaryImageOfPage: absoluteUrl(image),
    isPartOf: {
      "@type": "WebSite",
      name: "Get Estimates",
      url: SITE_URL,
    },
    publisher: {
      "@type": "Organization",
      name: "Get Estimates",
      url: SITE_URL,
      logo: absoluteUrl("/get-estimates-logo.png"),
    },
  };
}

function breadcrumbSchema(items) {
  return {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: items.map(([name, itemPath], index) => ({
      "@type": "ListItem",
      position: index + 1,
      name,
      item: absoluteUrl(itemPath),
    })),
  };
}

function siteNavigationSchema() {
  const navigationItems = [
    ["Home", "/"],
    ["Inspiration Gallery", "/inspiration-gallery/"],
    ["Blog", "/blog"],
    ["FAQs", "/faqs"],
    ["Privacy Policy", "/privacy-policy/"],
    ["Terms and Conditions", "/terms-conditions/"],
    ["Delete Account", "/account-deletion/"],
  ];

  return {
    "@context": "https://schema.org",
    "@type": "ItemList",
    name: "Get Estimates primary website links",
    itemListElement: navigationItems.map(([name, itemPath], index) => ({
      "@type": "SiteNavigationElement",
      position: index + 1,
      name,
      url: absoluteUrl(itemPath),
    })),
  };
}

function replaceTag(html, pattern, replacement) {
  return pattern.test(html) ? html.replace(pattern, replacement) : html.replace("</head>", `    ${replacement}\n  </head>`);
}

function buildSnapshotHtml(baseHtml, route) {
  const canonical = absoluteUrl(route.path);
  const image = absoluteUrl(route.image || DEFAULT_IMAGE);
  const escapedImage = escapeAttr(image);
  const escapedTitle = escapeAttr(route.title);
  const escapedDescription = escapeAttr(route.description);
  const robots = route.robots || "index,follow";
  const robotsContent = `${robots},max-snippet:-1,max-image-preview:large,max-video-preview:-1`;
  let html = baseHtml;

  html = html.replace(/<title>[\s\S]*?<\/title>/, `<title>${escapedTitle}</title>`);
  html = replaceTag(html, /<meta\s+name="description"\s+content="[^"]*"\s*\/>/, `<meta name="description" content="${escapedDescription}" />`);
  html = html.replace(/\s*<meta\s+name="keywords"\s+content="[^"]*"\s*\/>/, "");
  html = replaceTag(
    html,
    /<meta\s+name="robots"\s+content="[^"]*"\s*\/>/,
    `<meta name="robots" content="${robotsContent}" />`,
  );
  html = replaceTag(
    html,
    /<meta\s+name="googlebot"\s+content="[^"]*"\s*\/>/,
    `<meta name="googlebot" content="${robotsContent}" />`,
  );
  html = replaceTag(html, /<link rel="canonical" href="[^"]*" \/>/, `<link rel="canonical" href="${canonical}" />`);
  html = replaceTag(
    html,
    /<link rel="alternate" hreflang="en-PK" href="[^"]*" \/>/,
    `<link rel="alternate" hreflang="en-PK" href="${canonical}" />`,
  );
  html = replaceTag(
    html,
    /<link rel="alternate" hreflang="x-default" href="[^"]*" \/>/,
    `<link rel="alternate" hreflang="x-default" href="${canonical}" />`,
  );
  html = replaceTag(html, /<meta property="og:title" content="[^"]*" \/>/, `<meta property="og:title" content="${escapedTitle}" />`);
  html = replaceTag(
    html,
    /<meta\s+property="og:description"\s+content="[^"]*"\s*\/>/,
    `<meta property="og:description" content="${escapedDescription}" />`,
  );
  html = replaceTag(html, /<meta property="og:type" content="[^"]*" \/>/, `<meta property="og:type" content="${route.type === "article" ? "article" : "website"}" />`);
  html = replaceTag(html, /<meta property="og:url" content="[^"]*" \/>/, `<meta property="og:url" content="${canonical}" />`);
  html = replaceTag(html, /<meta property="og:image" content="[^"]*" \/>/, `<meta property="og:image" content="${escapedImage}" />`);
  // Replace the base image's optional metadata for each route, including external images.
  SOCIAL_IMAGE_PROPERTIES.forEach((property) => {
    html = html.replace(new RegExp(`\\s*<meta property="${property}" content="[^"]*"\\s*\\/>`, "g"), "");
  });
  const imagePropertiesHtml = Object.entries(getSocialImageProperties(image))
    .map(([property, content]) => `    <meta property="${property}" content="${escapeAttr(content)}" />`)
    .join("\n");
  html = html.replace(
    `<meta property="og:image" content="${escapedImage}" />`,
    `<meta property="og:image" content="${escapedImage}" />\n${imagePropertiesHtml}`,
  );
  html = replaceTag(html, /<meta property="og:image:alt" content="[^"]*" \/>/, `<meta property="og:image:alt" content="${escapedTitle}" />`);
  html = replaceTag(html, /<meta name="twitter:title" content="[^"]*" \/>/, `<meta name="twitter:title" content="${escapedTitle}" />`);
  html = replaceTag(
    html,
    /<meta\s+name="twitter:description"\s+content="[^"]*"\s*\/>/,
    `<meta name="twitter:description" content="${escapedDescription}" />`,
  );
  html = replaceTag(html, /<meta name="twitter:image" content="[^"]*" \/>/, `<meta name="twitter:image" content="${escapedImage}" />`);
  html = replaceTag(html, /<meta name="twitter:image:alt" content="[^"]*" \/>/, `<meta name="twitter:image:alt" content="${escapedTitle}" />`);

  const schema = JSON.stringify(route.structuredData ?? []).replace(/</g, "\\u003c");
  html = html.replace(
    "</head>",
    `    <script type="application/ld+json" id="static-route-structured-data">${schema}</script>\n  </head>`,
  );

  if (route.fallbackBodyHtml) {
    html = html.replace('<div id="root"></div>', `<div id="root">${route.fallbackBodyHtml}</div>`);
  }

  return html;
}

function detailStructuredData(route) {
  return [
    webPageSchema({ ...route, type: "ItemPage" }),
    breadcrumbSchema([
      ["Home", "/"],
      ["Inspiration Gallery", "/inspiration-gallery/"],
      [route.name, route.path],
    ]),
    {
      "@context": "https://schema.org",
      "@type": "CreativeWork",
      name: route.name,
      description: route.description,
      url: absoluteUrl(route.path),
      image: absoluteUrl(route.image),
      keywords: route.keywords.join(", "),
      publisher: {
        "@type": "Organization",
        name: SEO_SITE.name,
        url: SITE_URL,
      },
    },
  ];
}

function buildDetailRoute(item) {
  const itemId = (item.documentId ?? item.id)?.toString().trim();
  const name = plainSeoText(item.title) || "Inspiration Design";
  const originalDescription = item.descriptionText || item.description;
  const sourceDescription = isIndexableInspirationDescription(originalDescription)
    ? originalDescription
    : getInspirationDescriptionOverride(itemId) || originalDescription;
  const indexable = isIndexableInspirationDescription(sourceDescription);
  const description = buildInspirationDetailSeoDescription(sourceDescription, name, itemId);
  const pathValue = buildInspirationDetailPath(itemId);
  const image = item.imageUrl || item.fallbackImageUrl || DEFAULT_IMAGE;
  const updatedAt = item.updatedAtMs ? new Date(item.updatedAtMs) : new Date();
  const lastmod = Number.isNaN(updatedAt.getTime())
    ? new Date().toISOString().slice(0, 10)
    : updatedAt.toISOString().slice(0, 10);
  const route = {
    path: pathValue,
    title: buildInspirationDetailSeoTitle(name, itemId),
    name,
    description,
    image,
    type: "article",
    keywords: [...new Set([...(item.tags ?? []), item.categoryLabel, item.subCategoryLabel].filter(Boolean))],
    lastmod,
    indexable,
    robots: indexable ? "index,follow" : "noindex,follow",
  };

  route.structuredData = detailStructuredData(route);
  route.fallbackBodyHtml = [
    '<main class="inspiration-detail-seo-fallback">',
    '  <nav aria-label="Breadcrumb"><a href="/">Home</a> / <a href="/inspiration-gallery/">Inspiration Gallery</a></nav>',
    `  <h1>${escapeAttr(name)}</h1>`,
    `  <p>${escapeAttr(description)}</p>`,
    `  <img src="${escapeAttr(image)}" alt="${escapeAttr(`${name} design inspiration`)}" />`,
    "</main>",
  ].join("\n");
  return route;
}

async function loadDetailRoutes() {
  const galleryResult = await fetchCompleteInspirationSeoCatalog();
  if (galleryResult.source !== "firebase" || galleryResult.items.length === 0) {
    throw new Error("Live inspiration gallery data is required to generate complete SEO snapshots.");
  }

  const routesByPath = new Map();
  galleryResult.items.forEach((item) => {
    const itemId = (item.documentId ?? item.id)?.toString().trim();
    if (!itemId) return;
    const route = buildDetailRoute(item);
    routesByPath.set(route.path, route);
  });
  return [...routesByPath.values()];
}

function sitemapEntry(route) {
  return `  <url>
    <loc>${escapeXml(absoluteUrl(route.path))}</loc>
    <lastmod>${escapeXml(route.lastmod)}</lastmod>
    <changefreq>monthly</changefreq>
    <priority>0.6</priority>
    <image:image>
      <image:loc>${escapeXml(absoluteUrl(route.image))}</image:loc>
      <image:title>${escapeXml(route.name)}</image:title>
    </image:image>
  </url>`;
}

const baseHtml = (await readFile(BASE_HTML_PATH, "utf8")).replace(
  /\s*<script[^>]*id="static-route-structured-data"[^>]*>[\s\S]*?<\/script>/g,
  "",
);

const homeRoute = {
  ...HOME_SEO,
  structuredData: [
    webPageSchema({ ...HOME_SEO, type: "WebPage" }),
    siteNavigationSchema(),
    {
      "@context": "https://schema.org",
      "@type": "WebSite",
      name: SEO_SITE.name,
      alternateName: "GetEstimates.pk",
      url: SITE_URL,
      description: SEO_SITE.description,
    },
    {
      "@context": "https://schema.org",
      "@type": ["Organization", "HomeAndConstructionBusiness"],
      "@id": `${SITE_URL}/#organization`,
      name: SEO_SITE.name,
      alternateName: "GetEstimates.pk",
      url: SITE_URL,
      logo: absoluteUrl("/get-estimates-logo.png"),
      image: absoluteUrl(HOME_SEO.image),
      description: SEO_SITE.description,
      email: SEO_SITE.email,
      address: {
        "@type": "PostalAddress",
        ...SEO_SITE.address,
      },
      areaServed: SEO_SITE.country,
    },
  ],
};

await writeFile(BASE_HTML_PATH, buildSnapshotHtml(baseHtml, homeRoute));

await Promise.all(
  routes.map(async (route) => {
    const routeDir = path.join(DIST_DIR, route.path.replace(/^\//, ""));
    await mkdir(routeDir, { recursive: true });
    await writeFile(path.join(routeDir, "index.html"), buildSnapshotHtml(baseHtml, route));
  }),
);

const detailRoutes = await loadDetailRoutes();
await Promise.all(
  detailRoutes.map(async (route) => {
    const routeDir = path.join(DIST_DIR, route.path.replace(/^\//, ""));
    await mkdir(routeDir, { recursive: true });
    await writeFile(path.join(routeDir, "index.html"), buildSnapshotHtml(baseHtml, route));
  }),
);

const sitemapPath = path.join(DIST_DIR, "sitemap.xml");
const sitemap = await readFile(path.resolve("public", "sitemap.xml"), "utf8");
await writeFile(
  sitemapPath,
  sitemap.replace(
    "</urlset>",
    `${detailRoutes.filter((route) => route.indexable).map(sitemapEntry).join("\n")}\n</urlset>`,
  ),
);

await mkdir(path.dirname(SEO_CACHE_PATH), { recursive: true });
await writeFile(
  SEO_CACHE_PATH,
  JSON.stringify({ generatedAt: new Date().toISOString(), routes: detailRoutes }, null, 2),
);

console.log(
  `Generated ${routes.length} static route snapshots and ${detailRoutes.length} live inspiration detail snapshots ` +
    `(${detailRoutes.filter((route) => route.indexable).length} indexable).`,
);
