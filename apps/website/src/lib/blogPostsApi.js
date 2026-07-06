const ACTIVE_DOCS_CACHE_TTL_MS = 10 * 60 * 1000;
const DEFAULT_FIREBASE_PROJECT_ID = "get-estimates-pk";
const DEFAULT_FIREBASE_WEB_API_KEY = "AIzaSyBX7GXW_JgTvpFjNcbnLi0OTCQGdozXJgM";

const BLOG_FIELD_MASKS = [
  "slug",
  "title",
  "excerpt",
  "topic",
  "tag",
  "imageUrl",
  "status",
  "featured",
  "meta",
  "body",
  "bodyText",
  "publishedAt",
  "updatedAt",
  "createdAt",
];

const BLOG_CATEGORY_IMAGES = [
  { keywords: ["living", "lounge", "sofa", "furniture", "furnishing"], imageUrl: "/home-furnishing.jpg" },
  { keywords: ["bed", "bedroom", "wardrobe", "panel", "storage"], imageUrl: "/home-wardrobe-panels.jpg" },
  { keywords: ["dining", "office", "study", "space", "interior", "room"], imageUrl: "/home-space-designer.jpg" },
  { keywords: ["outdoor", "railing", "grill", "balcony", "safety"], imageUrl: "/home-railings-grills.jpg" },
  { keywords: ["entry", "door", "gate", "entrance"], imageUrl: "/home-doors-gate.jpg" },
  { keywords: ["window", "windows", "glass", "lighting"], imageUrl: "/home-windows.jpg" },
  { keywords: ["ceiling", "ceilings", "false ceiling"], imageUrl: "/home-ceilings.jpg" },
  { keywords: ["architecture", "elevation", "floor", "plan"], imageUrl: "/home-architecture.jpg" },
];

let cachedBlogResult = null;
let cachedBlogAt = 0;
let blogFetchInFlight = null;

function readEnv(name) {
  return import.meta.env?.[name]?.toString().trim() ?? "";
}

function fieldMaskQuery(fields) {
  return fields.map((field) => `&mask.fieldPaths=${encodeURIComponent(field)}`).join("");
}

function firestoreValueToJs(value) {
  if (!value || typeof value !== "object") return null;
  if ("stringValue" in value) return value.stringValue;
  if ("integerValue" in value) return Number(value.integerValue);
  if ("doubleValue" in value) return Number(value.doubleValue);
  if ("booleanValue" in value) return Boolean(value.booleanValue);
  if ("nullValue" in value) return null;
  if ("timestampValue" in value) return value.timestampValue;
  if ("arrayValue" in value) {
    return (value.arrayValue.values ?? []).map(firestoreValueToJs);
  }
  if ("mapValue" in value) {
    const entries = Object.entries(value.mapValue.fields ?? {});
    return Object.fromEntries(entries.map(([key, child]) => [key, firestoreValueToJs(child)]));
  }
  return null;
}

function readTimestampMillis(value) {
  if (!value) return 0;
  if (typeof value === "string") {
    const parsed = Date.parse(value);
    return Number.isFinite(parsed) ? parsed : 0;
  }
  return 0;
}

function normalizeBody(fields) {
  if (Array.isArray(fields.body)) {
    return fields.body.map((paragraph) => String(paragraph ?? "").trim()).filter(Boolean);
  }
  return String(fields.bodyText ?? "")
    .split(/\n{2,}/)
    .map((paragraph) => paragraph.trim())
    .filter(Boolean);
}

function firstNonEmpty(values) {
  return values.find((value) => typeof value === "string" && value.trim())?.trim() ?? "";
}

function imageForBlogCategory(value) {
  const text = String(value ?? "").trim().toLowerCase();
  if (!text) return "/home-furnishing.jpg";
  const match = BLOG_CATEGORY_IMAGES.find((row) => row.keywords.some((keyword) => text.includes(keyword)));
  return match?.imageUrl ?? "/home-furnishing.jpg";
}

function mapBlogPostDocument(row, index) {
  const doc = row.document ?? row;
  const fields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [key, firestoreValueToJs(value)]),
  );
  const id = doc.name?.split("/").pop() ?? fields.slug ?? `post-${index}`;
  const body = normalizeBody(fields);
  const title = String(fields.title ?? "").trim();
  if (!title) return null;
  return {
    id: String(fields.slug ?? id).trim() || id,
    documentId: id,
    topic: String(fields.topic ?? fields.tag ?? "Home ideas").trim() || "Home ideas",
    image: firstNonEmpty([
      fields.imageUrl?.toString().trim(),
      imageForBlogCategory(`${fields.topic ?? ""} ${fields.tag ?? ""} ${title}`),
    ]),
    tag: String(fields.tag ?? fields.topic ?? "Home ideas").trim() || "Home ideas",
    title,
    excerpt: String(fields.excerpt ?? "").trim(),
    meta: String(fields.meta ?? "").trim() || `${Math.max(1, Math.ceil(body.join(" ").split(/\s+/).filter(Boolean).length / 180))} min read`,
    featured: Boolean(fields.featured),
    body,
    publishedAtMs:
      readTimestampMillis(fields.publishedAt) ||
      readTimestampMillis(fields.updatedAt) ||
      readTimestampMillis(fields.createdAt),
  };
}

function getBlogConfig() {
  return {
    projectId: readEnv("VITE_FIREBASE_PROJECT_ID") || DEFAULT_FIREBASE_PROJECT_ID,
    apiKey: readEnv("VITE_FIREBASE_WEB_API_KEY") || DEFAULT_FIREBASE_WEB_API_KEY,
  };
}

async function loadPublishedBlogPosts() {
  const { projectId, apiKey } = getBlogConfig();
  if (!projectId || !apiKey) {
    return { posts: [], source: "fallback", error: "Missing Firebase env configuration." };
  }

  const endpoint =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents:runQuery?key=${apiKey}${fieldMaskQuery(BLOG_FIELD_MASKS)}`;

  const response = await fetch(endpoint, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      structuredQuery: {
        from: [{ collectionId: "blog_posts" }],
        where: {
          fieldFilter: {
            field: { fieldPath: "status" },
            op: "EQUAL",
            value: { stringValue: "published" },
          },
        },
        limit: 100,
      },
    }),
  });

  if (!response.ok) {
    throw new Error(`Firestore blog fetch failed with ${response.status}`);
  }

  const rows = await response.json();
  const posts = rows
    .map(mapBlogPostDocument)
    .filter(Boolean)
    .sort((left, right) => right.publishedAtMs - left.publishedAtMs);

  return {
    posts,
    source: posts.length > 0 ? "firebase" : "fallback",
    error: posts.length > 0 ? "" : "No published blog posts were returned.",
  };
}

export async function fetchPublishedBlogPosts() {
  const now = Date.now();
  if (cachedBlogResult && now - cachedBlogAt < ACTIVE_DOCS_CACHE_TTL_MS) {
    return cachedBlogResult;
  }
  if (blogFetchInFlight) return blogFetchInFlight;

  blogFetchInFlight = loadPublishedBlogPosts()
    .then((result) => {
      cachedBlogResult = result;
      cachedBlogAt = Date.now();
      blogFetchInFlight = null;
      return result;
    })
    .catch((error) => {
      blogFetchInFlight = null;
      throw error;
    });

  return blogFetchInFlight;
}
