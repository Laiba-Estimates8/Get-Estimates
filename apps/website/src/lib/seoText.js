export function plainSeoText(value = "") {
  return String(value)
    .replace(/<[^>]*>/g, " ")
    .replace(/^\s{0,3}#{1,6}\s+/gm, "")
    .replace(/\*\*([^*]+)\*\*/g, "$1")
    .replace(/__([^_]+)__/g, "$1")
    .replace(/\[([^\]]+)\]\([^)]+\)/g, "$1")
    .replace(/[`*_~>|]/g, " ")
    .replace(/\s+/g, " ")
    .replace(/^\s*(description|overview|details)\s*:?\s*/i, "")
    .trim();
}

export function buildSeoDescription(value, fallback, maxLength = 155) {
  const cleanValue = plainSeoText(value) || plainSeoText(fallback);
  if (cleanValue.length <= maxLength) return cleanValue;

  const clipped = cleanValue.slice(0, maxLength + 1);
  const sentenceBoundary = Math.max(
    clipped.lastIndexOf(". "),
    clipped.lastIndexOf("! "),
    clipped.lastIndexOf("? "),
  );
  if (sentenceBoundary >= Math.floor(maxLength * 0.65)) {
    return clipped.slice(0, sentenceBoundary + 1).trim();
  }

  const wordBoundary = clipped.lastIndexOf(" ");
  return `${clipped.slice(0, wordBoundary > 0 ? wordBoundary : maxLength).trim()}…`;
}

export function buildInspirationDesignReference(itemId = "") {
  const cleanId = String(itemId).replace(/[^a-z0-9]/gi, "").toUpperCase();
  return cleanId ? `GE-${cleanId.slice(-6)}` : "";
}

export function buildInspirationDetailSeoTitle(value, itemId = "", maxLength = 65) {
  const reference = buildInspirationDesignReference(itemId);
  const suffix = reference
    ? ` | ${reference} | Get Estimates`
    : " | Inspiration Design | Get Estimates";
  const cleanValue = plainSeoText(value) || "Inspiration Design";
  const availableLength = maxLength - suffix.length;
  const titleValue = cleanValue.length <= availableLength
    ? cleanValue
    : `${cleanValue.slice(0, Math.max(1, availableLength - 1)).trim()}…`;
  return `${titleValue}${suffix}`;
}

export function buildInspirationDetailSeoDescription(value, title, itemId, maxLength = 155) {
  const reference = buildInspirationDesignReference(itemId);
  const referenceText = reference ? ` Design reference: ${reference}.` : "";
  const fallback = `Explore ${plainSeoText(title) || "this design"} inspiration, planning details and estimate-ready ideas from Get Estimates.`;
  const availableLength = Math.max(80, maxLength - referenceText.length);
  const description = buildSeoDescription(value, fallback, availableLength);
  return `${description}${referenceText}`.trim();
}

export function isIndexableInspirationDescription(value) {
  return plainSeoText(value).length >= 80;
}
