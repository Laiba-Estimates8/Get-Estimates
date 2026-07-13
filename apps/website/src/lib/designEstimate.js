import {
  fetchInspirationGallery,
  fetchInspirationProductDetails,
} from "./inspirationGalleryApi";

/**
 * Detects when a customer is asking for a cost estimate of a home / room design,
 * e.g. "give me an estimate of a home design", "how much for a bedroom design?".
 * Must mention BOTH an estimate-ish word AND a design/room-ish word so that a
 * generic "how do estimates work?" is handled as a normal explanation instead.
 */
const ESTIMATE_REGEX =
  /\b(estimat\w*|cost\w*|price\w*|pricing|quot\w*|budget|how much|charges?|rate)\b/i;
const DESIGN_REGEX =
  /\b(design\w*|home|house|room|interior|living|bedroom|dining|office|outdoor|patio|entryway|kitchen|bathroom|kids?|vintage|decor|d[eé]cor|space|gallery|inspiration|setup|makeover|furnish\w*)\b/i;

export function isDesignEstimateRequest(message) {
  const text = message.toLowerCase();
  return ESTIMATE_REGEX.test(text) && DESIGN_REGEX.test(text);
}

/** Score gallery items by how many of their words appear in the customer's message. */
function pickBestMatch(items, message) {
  const text = message.toLowerCase();
  let best = items[0];
  let bestScore = -1;

  for (const item of items) {
    const haystack = [
      item.categoryLabel,
      item.primaryTag,
      item.title,
      ...(item.tags ?? []),
    ]
      .filter(Boolean)
      .join(" ")
      .toLowerCase();

    const words = new Set(
      haystack.split(/[^a-zà-ÿ]+/).filter((word) => word.length > 3),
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

function formatPriceAnchor(product) {
  if (!product) return "";
  if (typeof product.price === "number" && product.price > 0) {
    return `Reference price on file: PKR ${Number(product.price).toLocaleString()} (starting price for this design's feature piece).`;
  }
  if (
    typeof product.materialPricePerSqft === "number" &&
    product.materialPricePerSqft > 0
  ) {
    return `Reference material rate on file: PKR ${Number(
      product.materialPricePerSqft,
    ).toLocaleString()} per sq ft.`;
  }
  return "";
}

/**
 * Picks a relevant design from the Inspiration Gallery and builds:
 *  - `context`: a system-style string the LLM uses to produce the estimate.
 *  - `design`: structured data the chat UI renders as a clickable card.
 * Returns null if the gallery can't be loaded.
 */
export async function buildDesignEstimate(message) {
  let items = [];
  try {
    const result = await fetchInspirationGallery();
    items = result?.items ?? [];
  } catch {
    items = [];
  }

  if (!items.length) return null;

  const design = pickBestMatch(items, message);

  let product = null;
  try {
    const details = await fetchInspirationProductDetails(design.id);
    product = details?.product ?? null;
  } catch {
    product = null;
  }

  const link = `/inspiration-gallery/details/?id=${design.id}`;
  const priceAnchor = formatPriceAnchor(product);

  const context = `The customer asked for a COST ESTIMATE of a home/room design. Base your answer on this real design from our Inspiration Gallery (do not invent a different one):

DESIGN
- Title: ${design.title}
- Category: ${design.categoryLabel || design.primaryTag || "Home design"}
- Style: ${(design.tags ?? []).slice(0, 4).join(", ") || design.primaryTag || "—"}
- Description: ${design.description || "A curated Get Estimates design."}
- ${priceAnchor || "No fixed price is on file for this design — give a sensible estimated range."}
- View link (share this exact path): ${link}

HOW TO RESPOND
- Give a friendly, itemized estimate in Pakistani Rupees (PKR): list 3–5 main components (e.g. furniture, lighting, décor/textiles, installation) each with an approximate PKR range, then a clear TOTAL low–high range.
- Anchor the numbers to the reference price above when one is provided; otherwise estimate reasonable market ranges for this category in Pakistan.
- Make clear these are approximate ranges and the final price depends on size, materials, and finishes.
- End by inviting them to view the design (share the View link) or request a formal estimate from the team.
- Keep it well-structured and easy to scan.`;

  return {
    context,
    design: {
      id: design.id,
      title: design.title,
      categoryLabel: design.categoryLabel || design.primaryTag || "Design",
      imageUrl: design.imageUrl || "",
      link,
    },
  };
}
