import { fetchInspirationGallery } from "./inspirationGalleryApi";
import { INSPIRATION_GALLERY as FALLBACK_GALLERY } from "../data/furnitureDemo";
import { buildInspirationDetailPath } from "./inspirationRoutes";

const DESIGN_REFERENCE_REGEX =
  /\b(design\w*|interior\w*|architecture|architect|house\s*maps?|home\s*maps?|maps?|room|living\s*room|bedroom|kitchen|bathroom|ceiling|space\s*designer|gallery|inspiration|decor|d[eé]cor|estimate\w*|guidance|planning|style|renovation|makeover|ghar|gahr|naksha|naqsha|kamra|chhat|andaza|andazah|rehnumai|mashwara)\b|[\u0600-\u06ff]*(ڈیزائن|انٹیریئر|آرکیٹیکچر|نقشہ|گھر|کمرہ|کچن|چھت|تخمینہ|اندازہ|رہنمائی|مشورہ)[\u0600-\u06ff]*/i;

export function isDesignReferenceRequest(message) {
  return DESIGN_REFERENCE_REGEX.test(String(message || ""));
}

// Backwards-compatible export name used by older imports/tests.
export const isDesignEstimateRequest = isDesignReferenceRequest;

function withTimeout(promise, timeoutMs, fallback) {
  return Promise.race([
    promise,
    new Promise((resolve) => {
      window.setTimeout(() => resolve(fallback), timeoutMs);
    }),
  ]);
}

function pickBestMatch(items, message) {
  const text = String(message || "").toLowerCase();
  let best = items[0];
  let bestScore = -1;

  for (const item of items) {
    const haystack = [
      item.categoryLabel,
      item.primaryTag,
      item.title,
      item.description,
      ...(item.tags ?? []),
    ]
      .filter(Boolean)
      .join(" ")
      .toLowerCase();

    const words = new Set(
      haystack
        .split(/[^a-zà-ÿ\u0600-\u06ff]+/i)
        .filter((word) => word.length > 2),
    );

    let score = 0;
    for (const word of words) {
      if (text.includes(word)) score += 1;
    }

    if (score > bestScore) {
      bestScore = score;
      best = item;
    }
  }

  return best;
}

export async function buildDesignReference(message) {
  let items = FALLBACK_GALLERY;
  try {
    const result = await withTimeout(fetchInspirationGallery(), 1000, null);
    items = result?.items?.length ? result.items : FALLBACK_GALLERY;
  } catch {
    items = FALLBACK_GALLERY;
  }

  if (!items.length) return null;

  const design = pickBestMatch(items, message);
  const link = buildInspirationDetailPath(design.id);
  const categoryLabel = design.categoryLabel || design.primaryTag || "Design";

  return {
    context: `The customer is asking about design, interior, architecture, room planning, or estimate preparation. Use this real Inspiration Gallery item only as a style reference:

REFERENCE
- Title: ${design.title}
- Category: ${categoryLabel}
- Style tags: ${(design.tags ?? []).slice(0, 5).join(", ") || design.primaryTag || "Get Estimates inspiration"}
- Description: ${design.description || "A curated Get Estimates inspiration reference."}
- View link: ${link}

RULES
- Be polished, warm, and professional.
- Give guidance about style direction, measurements to collect, materials/finish considerations, and next steps.
- Do not provide any price, price range, quote, rate, package, discount, or budget amount.
- If the customer asks about price, quote, rate, discount, or budget, route them to Support Team for the real price.
- Invite them to open the Inspiration Gallery reference for visual direction.`,
    design: {
      id: design.id,
      title: design.title,
      categoryLabel,
      imageUrl: design.imageUrl || design.image || "",
      link,
    },
  };
}

// Backwards-compatible export name used by older imports/tests.
export const buildDesignEstimate = buildDesignReference;
