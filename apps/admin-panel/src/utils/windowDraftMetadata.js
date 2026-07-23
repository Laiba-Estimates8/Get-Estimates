export const WINDOW_DRAFT_SUBCATEGORIES = Object.freeze([
  { id: "sliding_window", label: "Sliding" },
  { id: "open_hinged_window", label: "Open Hinged" },
  { id: "fixed_window", label: "Fixed" },
]);

export const WINDOW_DRAFT_GLAZING_OPTIONS = Object.freeze([
  { id: "single", label: "Single Glaze" },
  { id: "double", label: "Double Glaze" },
  { id: "both", label: "Both" },
]);

export const WINDOW_DRAFT_GEORGIAN_DESIGNS = Object.freeze([
  { id: "grid_2x2", label: "2 × 2", verticalLines: 1, horizontalLines: 1 },
  { id: "grid_3x3", label: "3 × 3", verticalLines: 2, horizontalLines: 2 },
  { id: "grid_2x3", label: "2 × 3", verticalLines: 1, horizontalLines: 2 },
  { id: "grid_3x2", label: "3 × 2", verticalLines: 2, horizontalLines: 1 },
]);

const MANAGED_EXACT_TAGS = new Set([
  "windows",
  "aluminum",
  "sliding",
  "hinged",
  "open hinged",
  "fixed",
  "single glaze",
  "double glaze",
]);

const MANAGED_PREFIXES = [
  "home_category:",
  "window_type:",
  "window_glazing:",
  "glazing:",
  "georgian_bar:",
  "georgian_bar_design:",
  "georgian bar:",
  "georgian bar design:",
  "window_panels:",
  "panels:",
  "window_mesh:",
  "window_fly_mesh:",
  "mesh:",
  "zigzag fly mesh:",
];

function normalizedTags(tags) {
  return (Array.isArray(tags) ? tags : [])
    .map((tag) => String(tag ?? "").trim())
    .filter(Boolean);
}

function canonicalTagValue(tags, prefix) {
  const lowerPrefix = prefix.toLowerCase();
  for (const tag of normalizedTags(tags)) {
    const lower = tag.toLowerCase();
    if (lower.startsWith(lowerPrefix)) return lower.slice(lowerPrefix.length).trim();
  }
  return "";
}

export function isWindowsDraft(item) {
  const categoryId = String(item?.categoryId ?? "").trim().toLowerCase();
  const category = String(item?.category ?? item?.categoryLabel ?? "").trim().toLowerCase();
  return categoryId === "windows" || category === "windows";
}

export function parseWindowDraftOptions(tags) {
  const values = normalizedTags(tags);
  const lowerValues = values.map((tag) => tag.toLowerCase());
  let glazingAvailability = canonicalTagValue(values, "window_glazing:");
  if (!WINDOW_DRAFT_GLAZING_OPTIONS.some((option) => option.id === glazingAvailability)) {
    const hasSingle = lowerValues.includes("single glaze") || lowerValues.includes("glazing:single");
    const hasDouble = lowerValues.includes("double glaze") || lowerValues.includes("glazing:double");
    glazingAvailability = hasSingle && hasDouble ? "both" : hasDouble ? "double" : hasSingle ? "single" : "";
  }

  const georgianTag = canonicalTagValue(values, "georgian_bar:");
  const georgianBar = georgianTag === "yes" ? "yes" : georgianTag === "no" ? "no" : "";
  const designId = canonicalTagValue(values, "georgian_bar_design:");
  const georgianBarDesign = WINDOW_DRAFT_GEORGIAN_DESIGNS.some((design) => design.id === designId)
    ? designId
    : "";
  const panelRaw = Number.parseInt(canonicalTagValue(values, "window_panels:"), 10);
  const namespacedMesh =
    canonicalTagValue(values, "window_fly_mesh:") ||
    canonicalTagValue(values, "window_mesh:");
  const visibleMesh =
    canonicalTagValue(values, "zigzag fly mesh:") ||
    canonicalTagValue(values, "mesh:");
  const meshAvailability = ["yes", "no"].includes(namespacedMesh)
    ? namespacedMesh
    : ["yes", "no"].includes(visibleMesh)
      ? visibleMesh
      : "";

  return {
    glazingAvailability,
    georgianBar,
    georgianBarDesign,
    panelCount: Number.isInteger(panelRaw) && panelRaw >= 2 && panelRaw <= 4 ? panelRaw : null,
    meshAvailability,
  };
}

export function validateWindowDraftOptions(options) {
  const missing = [];
  const subCategoryId = String(options?.subCategoryId ?? "").trim();
  const glazingAvailability = String(options?.glazingAvailability ?? "").trim();
  const georgianBar = String(options?.georgianBar ?? "").trim();
  const includesDouble = glazingAvailability === "double" || glazingAvailability === "both";

  if (!WINDOW_DRAFT_SUBCATEGORIES.some((option) => option.id === subCategoryId)) {
    missing.push("Subcategory");
  }
  if (!WINDOW_DRAFT_GLAZING_OPTIONS.some((option) => option.id === glazingAvailability)) {
    missing.push("Glazing type");
  }
  if (includesDouble && !["yes", "no"].includes(georgianBar)) {
    missing.push("Georgian bar");
  }
  if (
    includesDouble &&
    georgianBar === "yes" &&
    !WINDOW_DRAFT_GEORGIAN_DESIGNS.some((design) => design.id === options?.georgianBarDesign)
  ) {
    missing.push("Georgian bar style");
  }
  if (subCategoryId && subCategoryId !== "fixed_window") {
    const panelCount = Number(options?.panelCount);
    if (!Number.isInteger(panelCount) || panelCount < 2 || panelCount > 4) {
      missing.push("Number of panels");
    }
    if (!["yes", "no"].includes(String(options?.meshAvailability ?? "").trim())) {
      missing.push(subCategoryId === "open_hinged_window" ? "Zigzag fly mesh" : "Mesh");
    }
  }
  return missing;
}

export function buildWindowDraftTags(existingTags, options) {
  const subcategory = WINDOW_DRAFT_SUBCATEGORIES.find((item) => item.id === options.subCategoryId);
  const glazing = WINDOW_DRAFT_GLAZING_OPTIONS.find((item) => item.id === options.glazingAvailability);
  const includesSingle = options.glazingAvailability === "single" || options.glazingAvailability === "both";
  const includesDouble = options.glazingAvailability === "double" || options.glazingAvailability === "both";
  const base = normalizedTags(existingTags).filter((tag) => {
    const lower = tag.toLowerCase();
    return !MANAGED_EXACT_TAGS.has(lower) && !MANAGED_PREFIXES.some((prefix) => lower.startsWith(prefix));
  });

  const next = [
    ...base,
    "Windows",
    "Aluminum",
    subcategory?.label,
    subcategory ? `window_type:${subcategory.id}` : "",
    glazing?.label,
    glazing ? `window_glazing:${glazing.id}` : "",
    includesSingle ? "Single Glaze" : "",
    includesSingle ? "glazing:single" : "",
    includesDouble ? "Double Glaze" : "",
    includesDouble ? "glazing:double" : "",
  ];

  if (includesDouble) {
    const georgianYes = options.georgianBar === "yes";
    next.push(`Georgian Bar: ${georgianYes ? "Yes" : "No"}`);
    next.push(`georgian_bar:${georgianYes ? "yes" : "no"}`);
    if (georgianYes) {
      const design = WINDOW_DRAFT_GEORGIAN_DESIGNS.find((item) => item.id === options.georgianBarDesign);
      if (design) next.push(`Georgian Bar Design: ${design.label}`);
      if (design) next.push(`georgian_bar_design:${design.id}`);
    }
  }

  if (subcategory && subcategory.id !== "fixed_window") {
    next.push(`Panels: ${options.panelCount}`);
    next.push(`window_panels:${options.panelCount}`);
    const meshYes = options.meshAvailability === "yes";
    if (subcategory.id === "open_hinged_window") {
      next.push(`Zigzag Fly Mesh: ${meshYes ? "Yes" : "No"}`);
      next.push(`window_fly_mesh:${meshYes ? "yes" : "no"}`);
    } else {
      next.push(`Mesh: ${meshYes ? "Yes" : "No"}`);
      next.push(`window_mesh:${meshYes ? "yes" : "no"}`);
    }
  }

  const seen = new Set();
  return next.filter((tag) => {
    const text = String(tag ?? "").trim();
    const key = text.toLowerCase();
    if (!text || seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}
