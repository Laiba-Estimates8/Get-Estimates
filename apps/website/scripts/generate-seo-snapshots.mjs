import { mkdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";

const SITE_URL = "https://get-estimates-website.web.app";
const DIST_DIR = path.resolve("dist");
const BASE_HTML_PATH = path.join(DIST_DIR, "index.html");
const DEFAULT_IMAGE = "/home-furnishing.jpg";

const routes = [
  {
    path: "/blog",
    title: "Interior Design Blog | Furniture Styling Tips | Get Estimates",
    description:
      "Read practical furniture styling tips, room design ideas, lighting rules, storage advice, and home inspiration from Get Estimates.",
    image: "/home-furnishing.jpg",
    type: "blog",
    keywords:
      "interior design blog, furniture styling tips, home inspiration, living room ideas, bedroom design, home office design",
    structuredData: [
      webPageSchema({
        type: "Blog",
        path: "/blog",
        title: "Interior Design Blog | Furniture Styling Tips | Get Estimates",
        description:
          "Read practical furniture styling tips, room design ideas, lighting rules, storage advice, and home inspiration from Get Estimates.",
        image: "/home-furnishing.jpg",
      }),
      breadcrumbSchema([
        ["Home", "/"],
        ["Blog", "/blog"],
      ]),
    ],
  },
  {
    path: "/inspiration-gallery",
    title: "Inspiration Gallery | Live Home Design Ideas | Get Estimates",
    description:
      "Browse live home design inspiration for doors, windows, railings, wardrobes, ceilings, room design, furnishing, and marble or tile projects.",
    image: "/home-space-designer.jpg",
    type: "website",
    keywords:
      "inspiration gallery, home design ideas, furniture inspiration, project estimate ideas, doors and gates, windows, wardrobes and panels, ceiling design",
    structuredData: [
      webPageSchema({
        type: "CollectionPage",
        path: "/inspiration-gallery",
        title: "Inspiration Gallery | Live Home Design Ideas | Get Estimates",
        description:
          "Browse live home design inspiration for doors, windows, railings, wardrobes, ceilings, room design, furnishing, and marble or tile projects.",
        image: "/home-space-designer.jpg",
      }),
      breadcrumbSchema([
        ["Home", "/"],
        ["Inspiration Gallery", "/inspiration-gallery"],
      ]),
    ],
  },
  {
    path: "/faqs",
    title: "FAQs | Home Estimates, Delivery & Design Help | Get Estimates",
    description:
      "Find answers about estimates, furniture categories, live inspiration gallery, delivery, installation, and support.",
    image: "/home-furnishing.jpg",
    type: "website",
    keywords: "Get Estimates FAQs, home estimate questions, furniture delivery help, design support FAQs",
    structuredData: [
      webPageSchema({
        type: "FAQPage",
        path: "/faqs",
        title: "FAQs | Home Estimates, Delivery & Design Help | Get Estimates",
        description:
          "Find answers about estimates, furniture categories, live inspiration gallery, delivery, installation, and support.",
        image: "/home-furnishing.jpg",
      }),
      breadcrumbSchema([
        ["Home", "/"],
        ["FAQs", "/faqs"],
      ]),
    ],
  },
  {
    path: "/privacy-policy",
    title: "Privacy Policy | Get Estimates",
    description:
      "Learn how Get Estimates collects, uses, protects, and manages information submitted through the website.",
    image: "/home-furnishing.jpg",
    type: "website",
    keywords: "Get Estimates privacy policy, website privacy, home estimate data privacy",
    structuredData: [
      webPageSchema({
        path: "/privacy-policy",
        title: "Privacy Policy | Get Estimates",
        description:
          "Learn how Get Estimates collects, uses, protects, and manages information submitted through the website.",
        image: "/home-furnishing.jpg",
      }),
      breadcrumbSchema([
        ["Home", "/"],
        ["Privacy Policy", "/privacy-policy"],
      ]),
    ],
  },
  {
    path: "/terms-conditions",
    title: "Terms and Conditions | Get Estimates",
    description:
      "Review the terms for using Get Estimates, requesting estimates, browsing inspiration, and contacting support.",
    image: "/home-furnishing.jpg",
    type: "website",
    keywords: "Get Estimates terms, home estimate website terms, furniture estimate terms",
    structuredData: [
      webPageSchema({
        path: "/terms-conditions",
        title: "Terms and Conditions | Get Estimates",
        description:
          "Review the terms for using Get Estimates, requesting estimates, browsing inspiration, and contacting support.",
        image: "/home-furnishing.jpg",
      }),
      breadcrumbSchema([
        ["Home", "/"],
        ["Terms and Conditions", "/terms-conditions"],
      ]),
    ],
  },
];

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
    isPartOf: {
      "@type": "WebSite",
      name: "Get Estimates",
      url: SITE_URL,
    },
    publisher: {
      "@type": "Organization",
      name: "Get Estimates",
      url: SITE_URL,
      logo: absoluteUrl("/logo-dark-transparent.png"),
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

function replaceTag(html, pattern, replacement) {
  return pattern.test(html) ? html.replace(pattern, replacement) : html.replace("</head>", `    ${replacement}\n  </head>`);
}

function buildSnapshotHtml(baseHtml, route) {
  const canonical = absoluteUrl(route.path);
  const image = absoluteUrl(route.image || DEFAULT_IMAGE);
  const escapedTitle = escapeAttr(route.title);
  const escapedDescription = escapeAttr(route.description);
  const escapedKeywords = escapeAttr(route.keywords || "");
  let html = baseHtml;

  html = html.replace(/<title>[\s\S]*?<\/title>/, `<title>${escapedTitle}</title>`);
  html = replaceTag(html, /<meta name="description" content="[^"]*" \/>/, `<meta name="description" content="${escapedDescription}" />`);
  html = replaceTag(html, /<meta name="keywords" content="[^"]*" \/>/, `<meta name="keywords" content="${escapedKeywords}" />`);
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
    /<meta property="og:description" content="[^"]*" \/>/,
    `<meta property="og:description" content="${escapedDescription}" />`,
  );
  html = replaceTag(html, /<meta property="og:type" content="[^"]*" \/>/, `<meta property="og:type" content="${route.type || "website"}" />`);
  html = replaceTag(html, /<meta property="og:url" content="[^"]*" \/>/, `<meta property="og:url" content="${canonical}" />`);
  html = replaceTag(html, /<meta property="og:image" content="[^"]*" \/>/, `<meta property="og:image" content="${image}" />`);
  html = replaceTag(html, /<meta property="og:image:alt" content="[^"]*" \/>/, `<meta property="og:image:alt" content="${escapedTitle}" />`);
  html = replaceTag(html, /<meta name="twitter:title" content="[^"]*" \/>/, `<meta name="twitter:title" content="${escapedTitle}" />`);
  html = replaceTag(
    html,
    /<meta name="twitter:description" content="[^"]*" \/>/,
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

await Promise.all(
  routes.map(async (route) => {
    const routeDir = path.join(DIST_DIR, route.path.replace(/^\//, ""));
    await mkdir(routeDir, { recursive: true });
    await writeFile(path.join(routeDir, "index.html"), buildSnapshotHtml(baseHtml, route));
  }),
);

console.log(`Generated ${routes.length} static SEO route snapshots.`);
