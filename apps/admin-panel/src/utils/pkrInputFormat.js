/** Strip everything except digits (for PKR integer entry). */
export function pkrDigitsOnly(value) {
  return String(value ?? "").replace(/\D/g, "");
}

/** Insert grouping commas in a digit-only string (e.g. "150000" → "150,000"). */
export function addCommasToDigitString(digits) {
  const d = pkrDigitsOnly(digits);
  if (!d) return "";
  return d.replace(/\B(?=(\d{3})+(?!\d))/g, ",");
}

/**
 * Apply while typing: keep digits only, show commas.
 * @param {string} rawInput
 */
export function formatPkrInputChange(rawInput) {
  return addCommasToDigitString(pkrDigitsOnly(rawInput));
}

/**
 * Parse formatted display to integer PKR amount or null if empty.
 * @param {string} formatted e.g. "150,000"
 */
export function formattedPkrToNumber(formatted) {
  const d = pkrDigitsOnly(formatted);
  if (!d) return null;
  const n = Number(d);
  if (Number.isNaN(n)) return null;
  return n;
}

/**
 * Initial display from Firestore number.
 * @param {number | null | undefined} n
 */
export function numberToFormattedPkr(n) {
  if (n === null || n === undefined || Number.isNaN(Number(n))) return "";
  return addCommasToDigitString(String(Math.round(Number(n))));
}

/** True if formatted string represents a different amount than saved (including empty vs non-empty). */
export function isPkrDirty(formatted, savedNumber) {
  const parsed = formattedPkrToNumber(formatted);
  if (parsed === null && (savedNumber === null || savedNumber === undefined)) return false;
  if (parsed === null && savedNumber != null) return true;
  if (parsed != null && (savedNumber === null || savedNumber === undefined)) return true;
  if (parsed === null || savedNumber === null) return parsed !== savedNumber;
  return Math.round(parsed) !== Math.round(Number(savedNumber));
}
