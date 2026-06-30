const SITE_URL = "https://get-estimates-website.web.app";
const DEFAULT_IMAGE = "/home-furnishing.jpg";

function absoluteUrl(path = "/") {
  if (/^https?:\/\//i.test(path)) return path;
  return `${SITE_URL}${path.startsWith("/") ? path : `/${path}`}`;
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

  const canonicalUrl = absoluteUrl(path);
  const imageUrl = absoluteUrl(image);
  document.title = title;

  upsertMeta('meta[name="description"]', { name: "description", content: description });
  upsertMeta('meta[name="robots"]', { name: "robots", content: robots });
  upsertMeta('meta[property="og:title"]', { property: "og:title", content: title });
  upsertMeta('meta[property="og:description"]', { property: "og:description", content: description });
  upsertMeta('meta[property="og:type"]', { property: "og:type", content: type });
  upsertMeta('meta[property="og:url"]', { property: "og:url", content: canonicalUrl });
  upsertMeta('meta[property="og:image"]', { property: "og:image", content: imageUrl });
  upsertMeta('meta[name="twitter:card"]', { name: "twitter:card", content: "summary_large_image" });
  upsertMeta('meta[name="twitter:title"]', { name: "twitter:title", content: title });
  upsertMeta('meta[name="twitter:description"]', { name: "twitter:description", content: description });
  upsertMeta('meta[name="twitter:image"]', { name: "twitter:image", content: imageUrl });
  upsertLink('link[rel="canonical"]', { rel: "canonical", href: canonicalUrl });

  const scriptId = "page-structured-data";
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
    name: "Get Estimates",
    url: SITE_URL,
    potentialAction: {
      "@type": "SearchAction",
      target: `${SITE_URL}/inspiration-gallery?q={search_term_string}`,
      "query-input": "required name=search_term_string",
    },
  };
}

export function getOrganizationStructuredData() {
  return {
    "@context": "https://schema.org",
    "@type": "Organization",
    name: "Get Estimates",
    alternateName: "Murad Furnihome",
    url: SITE_URL,
    logo: absoluteUrl("/logo-dark-transparent.png"),
    sameAs: [
      "https://www.facebook.com/getestimates.pk/",
      "https://www.instagram.com/getestimates.pk/",
      "https://x.com/getestimates",
    ],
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
    name: "Get Estimates",
    alternateName: "Murad Furnihome",
    url: SITE_URL,
    image: absoluteUrl(DEFAULT_IMAGE),
    logo: absoluteUrl("/logo-dark-transparent.png"),
    description:
      "Furniture, interior design inspiration, project estimates, delivery, and installation support for home improvement projects.",
    areaServed: "Pakistan",
    email: "laiba.getestimates.pk@gmail.com",
    sameAs: [
      "https://www.facebook.com/getestimates.pk/",
      "https://www.instagram.com/getestimates.pk/",
      "https://x.com/getestimates",
    ],
    makesOffer: [
      {
        "@type": "Offer",
        itemOffered: {
          "@type": "Service",
          name: "Home project estimates",
        },
      },
      {
        "@type": "Offer",
        itemOffered: {
          "@type": "Service",
          name: "Interior design inspiration and support",
        },
      },
    ],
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
      image: absoluteUrl(post.image),
      author: {
        "@type": "Organization",
        name: "Get Estimates",
      },
      publisher: {
        "@type": "Organization",
        name: "Get Estimates",
        logo: {
          "@type": "ImageObject",
          url: absoluteUrl("/logo-dark-transparent.png"),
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
    itemListElement: items.slice(0, 24).map((item, index) => ({
      "@type": "ListItem",
      position: index + 1,
      url: absoluteUrl(`/inspiration-gallery/details?id=${encodeURIComponent(item.documentId ?? item.id)}`),
      name: item.title,
      image: absoluteUrl(item.imageUrl),
    })),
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
      name: "Get Estimates",
      logo: {
        "@type": "ImageObject",
        url: absoluteUrl("/logo-dark-transparent.png"),
      },
    },
  };
}
