import { SEO_SITE } from "../data/seoMetadata";
import { buildInspirationDetailPath } from "./inspirationRoutes";
import { getSocialImageProperties, SOCIAL_IMAGE_PROPERTIES } from "./socialPreview.js";

const SITE_URL = SEO_SITE.url;
const DEFAULT_IMAGE = "/home-furnishing.jpg";
const BRAND_NAME = SEO_SITE.name;
const BRAND_DESCRIPTION = SEO_SITE.description;
const BRAND_EMAIL = SEO_SITE.email;
const SOCIAL_PROFILES = [
  "https://www.facebook.com/getestimates.pk/",
  "https://www.instagram.com/getestimates.pk/",
  "https://x.com/getestimates",
];

function absoluteUrl(path = "/") {
  if (/^https?:\/\//i.test(path)) return path;
  return `${SITE_URL}${path.startsWith("/") ? path : `/${path}`}`;
}

export function canonicalPath(path = "/") {
  const [pathnameWithQuery = "/", hash = ""] = path.split("#");
  const [pathname = "/", query = ""] = pathnameWithQuery.split("?");
  const normalizedPathname =
    pathname === "/" ? "/" : `${pathname.replace(/\/+$/, "")}/`;
  const normalizedQuery = query ? `?${query}` : "";
  const normalizedHash = hash ? `#${hash}` : "";
  return `${normalizedPathname}${normalizedQuery}${normalizedHash}`;
}

function upsertMeta(selector, attributes) {
  let element = document.head.querySelector(selector);
  if (!element) {
    element = document.createElement("meta");
    document.head.appendChild(element);
  }

  Object.entries(attributes).forEach(([key, value]) => {
    element.setAttribute(key, value);
  });
}

function upsertLink(selector, attributes) {
  let element = document.head.querySelector(selector);
  if (!element) {
    element = document.createElement("link");
    document.head.appendChild(element);
  }

  Object.entries(attributes).forEach(([key, value]) => {
    element.setAttribute(key, value);
  });
}

export function setSeo({
  title,
  description,
  path = "/",
  image = DEFAULT_IMAGE,
  type = "website",
  robots = "index,follow",
  structuredData,
}) {
  if (typeof document === "undefined") return;

  const canonicalUrl = absoluteUrl(canonicalPath(path));
  const imageUrl = absoluteUrl(image);
  document.title = title;

  upsertMeta('meta[name="description"]', { name: "description", content: description });
  const robotsContent = `${robots},max-snippet:-1,max-image-preview:large,max-video-preview:-1`;
  upsertMeta('meta[name="robots"]', { name: "robots", content: robotsContent });
  upsertMeta('meta[name="googlebot"]', { name: "googlebot", content: robotsContent });
  upsertMeta('meta[name="author"]', { name: "author", content: BRAND_NAME });
  upsertMeta('meta[name="application-name"]', { name: "application-name", content: BRAND_NAME });
  upsertMeta('meta[name="apple-mobile-web-app-title"]', {
    name: "apple-mobile-web-app-title",
    content: BRAND_NAME,
  });
  upsertMeta('meta[name="format-detection"]', { name: "format-detection", content: "telephone=no" });
  document.head.querySelector('meta[name="keywords"]')?.remove();
  upsertMeta('meta[property="og:site_name"]', { property: "og:site_name", content: BRAND_NAME });
  upsertMeta('meta[property="og:locale"]', { property: "og:locale", content: "en_PK" });
  upsertMeta('meta[property="og:title"]', { property: "og:title", content: title });
  upsertMeta('meta[property="og:description"]', { property: "og:description", content: description });
  upsertMeta('meta[property="og:type"]', { property: "og:type", content: type === "article" ? "article" : "website" });
  upsertMeta('meta[property="og:url"]', { property: "og:url", content: canonicalUrl });
  upsertMeta('meta[property="og:image"]', { property: "og:image", content: imageUrl });
  const imageProperties = getSocialImageProperties(imageUrl);
  SOCIAL_IMAGE_PROPERTIES.forEach((property) => {
    const selector = `meta[property="${property}"]`;
    if (imageProperties[property]) {
      upsertMeta(selector, { property, content: imageProperties[property] });
    } else {
      document.head.querySelector(selector)?.remove();
    }
  });
  upsertMeta('meta[property="og:image:alt"]', { property: "og:image:alt", content: title });
  upsertMeta('meta[name="twitter:card"]', { name: "twitter:card", content: "summary_large_image" });
  upsertMeta('meta[name="twitter:site"]', { name: "twitter:site", content: "@getestimates" });
  upsertMeta('meta[name="twitter:title"]', { name: "twitter:title", content: title });
  upsertMeta('meta[name="twitter:description"]', { name: "twitter:description", content: description });
  upsertMeta('meta[name="twitter:image"]', { name: "twitter:image", content: imageUrl });
  upsertMeta('meta[name="twitter:image:alt"]', { name: "twitter:image:alt", content: title });
  upsertLink('link[rel="canonical"]', { rel: "canonical", href: canonicalUrl });
  upsertLink('link[rel="alternate"][hreflang="en-PK"]', {
    rel: "alternate",
    hreflang: "en-PK",
    href: canonicalUrl,
  });
  upsertLink('link[rel="alternate"][hreflang="x-default"]', {
    rel: "alternate",
    hreflang: "x-default",
    href: canonicalUrl,
  });

  const scriptId = "page-structured-data";
  document.getElementById("static-route-structured-data")?.remove();
  document.getElementById(scriptId)?.remove();
  if (structuredData) {
    const script = document.createElement("script");
    script.id = scriptId;
    script.type = "application/ld+json";
    script.textContent = JSON.stringify(structuredData);
    document.head.appendChild(script);
  }
}

export function getWebsiteStructuredData() {
  return {
    "@context": "https://schema.org",
    "@type": "WebSite",
    name: BRAND_NAME,
    alternateName: "GetEstimates.pk",
    url: SITE_URL,
    description: BRAND_DESCRIPTION,
    publisher: {
      "@id": `${SITE_URL}/#organization`,
    },
  };
}

export function getSiteNavigationStructuredData() {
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
    itemListElement: navigationItems.map(([name, path], index) => ({
      "@type": "SiteNavigationElement",
      position: index + 1,
      name,
      url: absoluteUrl(path),
    })),
  };
}

export function getOrganizationStructuredData() {
  return {
    "@context": "https://schema.org",
    "@type": "Organization",
    "@id": `${SITE_URL}/#organization`,
    name: BRAND_NAME,
    alternateName: "GetEstimates.pk",
    url: SITE_URL,
    logo: absoluteUrl("/get-estimates-logo.png"),
    image: absoluteUrl(DEFAULT_IMAGE),
    description: BRAND_DESCRIPTION,
    email: BRAND_EMAIL,
    address: {
      "@type": "PostalAddress",
      ...SEO_SITE.address,
    },
    areaServed: SEO_SITE.country,
    sameAs: SOCIAL_PROFILES,
  };
}

export function getWebPageStructuredData({ title, description, path = "/", image = DEFAULT_IMAGE, type = "WebPage" }) {
  return {
    "@context": "https://schema.org",
    "@type": type,
    name: title,
    description,
    url: absoluteUrl(path),
    image: absoluteUrl(image),
    primaryImageOfPage: absoluteUrl(image),
    isPartOf: {
      "@type": "WebSite",
      name: BRAND_NAME,
      url: SITE_URL,
    },
    publisher: {
      "@id": `${SITE_URL}/#organization`,
    },
  };
}

export function getBreadcrumbStructuredData(items) {
  return {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: items.map((item, index) => ({
      "@type": "ListItem",
      position: index + 1,
      name: item.name,
      item: absoluteUrl(item.path),
    })),
  };
}

export function getHomeServiceStructuredData() {
  return {
    "@context": "https://schema.org",
    "@type": "HomeAndConstructionBusiness",
    "@id": `${SITE_URL}/#home-services`,
    name: BRAND_NAME,
    alternateName: "GetEstimates.pk",
    url: SITE_URL,
    image: absoluteUrl(DEFAULT_IMAGE),
    logo: absoluteUrl("/get-estimates-logo.png"),
    description: BRAND_DESCRIPTION,
    address: {
      "@type": "PostalAddress",
      ...SEO_SITE.address,
    },
    areaServed: SEO_SITE.country,
    email: BRAND_EMAIL,
    sameAs: SOCIAL_PROFILES,
    contactPoint: {
      "@type": "ContactPoint",
      contactType: "customer support",
      email: BRAND_EMAIL,
      areaServed: "PK",
      availableLanguage: ["en"],
    },
    makesOffer: [
      {
        "@type": "Offer",
        itemOffered: {
          "@type": "Service",
          name: "Preliminary home project cost estimates",
          areaServed: SEO_SITE.country,
        },
      },
      {
        "@type": "Offer",
        itemOffered: {
          "@type": "Service",
          name: "Home design inspiration and fabricator matching",
          areaServed: SEO_SITE.country,
        },
      },
    ],
  };
}

export function getServiceCatalogStructuredData() {
  const services = [
    "Main gates inspiration and estimates",
    "Entrance doors inspiration and estimates",
    "Room doors inspiration and estimates",
    "Windows inspiration",
    "Railings inspiration and estimates",
    "Safety grills inspiration and estimates",
    "Kitchen cabinets inspiration",
    "Clothing wardrobe inspiration",
    "Wardrobe panels inspiration and estimates",
    "Space designer room inspiration",
    "Ceilings inspiration and estimates",
    "Architecture inspiration",
  ];

  return {
    "@context": "https://schema.org",
    "@type": "OfferCatalog",
    name: "Get Estimates home project categories",
    itemListElement: services.map((name) => ({
      "@type": "Offer",
      itemOffered: {
        "@type": "Service",
        name,
        provider: {
          "@id": `${SITE_URL}/#organization`,
        },
      },
    })),
  };
}

export function getFaqStructuredData(faqs) {
  return {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: faqs.map((item) => ({
      "@type": "Question",
      name: item.question,
      acceptedAnswer: {
        "@type": "Answer",
        text: item.answer,
      },
    })),
  };
}

export function getBlogStructuredData({ posts }) {
  return {
    "@context": "https://schema.org",
    "@type": "Blog",
    name: "Get Estimates Interior Design Blog",
    url: absoluteUrl("/blog"),
    blogPost: posts.map((post) => ({
      "@type": "BlogPosting",
      headline: post.title,
      description: post.excerpt,
      url: absoluteUrl(`/blog#${post.id}`),
      image: absoluteUrl(post.image),
      author: {
        "@type": "Organization",
        name: BRAND_NAME,
      },
      publisher: {
        "@type": "Organization",
        name: BRAND_NAME,
        logo: {
          "@type": "ImageObject",
          url: absoluteUrl("/get-estimates-logo.png"),
        },
      },
      mainEntityOfPage: absoluteUrl("/blog"),
    })),
  };
}

export function getGalleryItemListStructuredData(items) {
  return {
    "@context": "https://schema.org",
    "@type": "ItemList",
    name: "Get Estimates Inspiration Gallery",
    itemListElement: items.map((item, index) => ({
      "@type": "ListItem",
      position: index + 1,
      url: absoluteUrl(buildInspirationDetailPath(item.documentId ?? item.id)),
      name: item.title,
      image: absoluteUrl(item.imageUrl),
    })),
  };
}

export function getGalleryCollectionStructuredData({ title, description, path, items = [] }) {
  return {
    "@context": "https://schema.org",
    "@type": "CollectionPage",
    name: title,
    description,
    url: absoluteUrl(path),
    mainEntity: getGalleryItemListStructuredData(items),
    publisher: {
      "@id": `${SITE_URL}/#organization`,
    },
  };
}

export function getCreativeWorkStructuredData({ title, description, image, path, keywords = [] }) {
  return {
    "@context": "https://schema.org",
    "@type": "CreativeWork",
    name: title,
    description,
    image: image ? absoluteUrl(image) : undefined,
    url: absoluteUrl(path),
    keywords: keywords.join(", "),
    publisher: {
      "@type": "Organization",
      name: BRAND_NAME,
      logo: {
        "@type": "ImageObject",
        url: absoluteUrl("/get-estimates-logo.png"),
      },
    },
  };
}
