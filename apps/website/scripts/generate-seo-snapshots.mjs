import { mkdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import {
  GALLERY_ROUTE_SEO,
  HOME_SEO,
  SEO_SITE,
  STATIC_PAGE_SEO,
} from "../src/data/seoMetadata.js";

const SITE_URL = SEO_SITE.url;
const DIST_DIR = path.resolve("dist");
const BASE_HTML_PATH = path.join(DIST_DIR, "index.html");
const DEFAULT_IMAGE = "/home-furnishing.jpg";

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

  return [
    webPageSchema({ ...route, type: pageType }),
    breadcrumbSchema(breadcrumbs),
  ];
}

const routes = [
  ...Object.values(STATIC_PAGE_SEO),
  ...GALLERY_ROUTE_SEO,
].map((route) => ({
  ...route,
  image: route.image || route.fallbackImage || DEFAULT_IMAGE,
  structuredData: routeStructuredData(route),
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
  const escapedTitle = escapeAttr(route.title);
  const escapedDescription = escapeAttr(route.description);
  let html = baseHtml;

  html = html.replace(/<title>[\s\S]*?<\/title>/, `<title>${escapedTitle}</title>`);
  html = replaceTag(html, /<meta\s+name="description"\s+content="[^"]*"\s*\/>/, `<meta name="description" content="${escapedDescription}" />`);
  html = html.replace(/\s*<meta\s+name="keywords"\s+content="[^"]*"\s*\/>/, "");
  html = replaceTag(
    html,
    /<meta\s+name="robots"\s+content="[^"]*"\s*\/>/,
    '<meta name="robots" content="index,follow,max-snippet:-1,max-image-preview:large,max-video-preview:-1" />',
  );
  html = replaceTag(
    html,
    /<meta\s+name="googlebot"\s+content="[^"]*"\s*\/>/,
    '<meta name="googlebot" content="index,follow,max-snippet:-1,max-image-preview:large,max-video-preview:-1" />',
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
  html = replaceTag(html, /<meta property="og:type" content="[^"]*" \/>/, `<meta property="og:type" content="${route.type || "website"}" />`);
  html = replaceTag(html, /<meta property="og:url" content="[^"]*" \/>/, `<meta property="og:url" content="${canonical}" />`);
  html = replaceTag(html, /<meta property="og:image" content="[^"]*" \/>/, `<meta property="og:image" content="${image}" />`);
  html = replaceTag(html, /<meta property="og:image:alt" content="[^"]*" \/>/, `<meta property="og:image:alt" content="${escapedTitle}" />`);
  html = replaceTag(html, /<meta name="twitter:title" content="[^"]*" \/>/, `<meta name="twitter:title" content="${escapedTitle}" />`);
  html = replaceTag(
    html,
    /<meta\s+name="twitter:description"\s+content="[^"]*"\s*\/>/,
    `<meta name="twitter:description" content="${escapedDescription}" />`,
  );
  html = replaceTag(html, /<meta name="twitter:image" content="[^"]*" \/>/, `<meta name="twitter:image" content="${image}" />`);
  html = replaceTag(html, /<meta name="twitter:image:alt" content="[^"]*" \/>/, `<meta name="twitter:image:alt" content="${escapedTitle}" />`);

  const schema = JSON.stringify(route.structuredData ?? []).replace(/</g, "\\u003c");
  html = html.replace(
    "</head>",
    `    <script type="application/ld+json" id="static-route-structured-data">${schema}</script>\n  </head>`,
  );

  return html;
}

const baseHtml = await readFile(BASE_HTML_PATH, "utf8");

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

console.log(`Generated ${routes.length} static SEO route snapshots.`);
