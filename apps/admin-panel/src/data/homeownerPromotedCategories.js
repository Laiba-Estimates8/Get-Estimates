export const HOMEOWNER_PROMOTED_CATEGORIES = [
  { id: "main_gate", label: "Main Gates", categoryId: "doors_gate", subCategoryId: "main_gate" },
  { id: "entrance_door", label: "Entrance Doors", categoryId: "doors_gate", subCategoryId: "entrance_door" },
  { id: "room_door", label: "Room Doors", categoryId: "doors_gate", subCategoryId: "room_door" },
  { id: "windows", label: "Windows", categoryId: "windows", subCategoryId: "" },
  { id: "railings", label: "Railings", categoryId: "railings_grills", subCategoryId: "railings" },
  { id: "safety_grills", label: "Safety Grills", categoryId: "railings_grills", subCategoryId: "safety_grills" },
  { id: "kitchen_wardrobe", label: "Kitchen Cabinets", categoryId: "wardrobe_panels", subCategoryId: "kitchen_wardrobe" },
  { id: "clothing_wardrobe", label: "Clothing Wardrobe", categoryId: "wardrobe_panels", subCategoryId: "clothing_wardrobe" },
  { id: "aluminum_panel", label: "Wardrobe Panels", categoryId: "wardrobe_panels", subCategoryId: "aluminum_panel" },
  { id: "space_designer", label: "Space Designer", categoryId: "space_designer", subCategoryId: "" },
  { id: "ceilings", label: "Ceilings", categoryId: "ceilings", subCategoryId: "" },
  { id: "architecture", label: "Architecture", categoryId: "architecture", subCategoryId: "" },
];

export function homeownerPromotedCategory(id) {
  return HOMEOWNER_PROMOTED_CATEGORIES.find((item) => item.id === id) ?? null;
}

export function homeownerPromotedCategoryForStorage(categoryId, subCategoryId = "") {
  const exact = HOMEOWNER_PROMOTED_CATEGORIES.find(
    (item) => item.categoryId === categoryId && item.subCategoryId === subCategoryId,
  );
  if (exact) return exact;
  return HOMEOWNER_PROMOTED_CATEGORIES.find(
    (item) => item.categoryId === categoryId && !item.subCategoryId,
  ) ?? null;
}

function normalizedCategoryToken(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/&/g, "and")
    .replace(/[^a-z0-9]+/g, "");
}

const CATEGORY_PARENT_ALIASES = {
  doors_gate: ["doorsgate", "doorsandgate"],
  windows: ["window", "windows"],
  railings_grills: ["railingsgrills", "railingsandgrills", "safetygrills"],
  wardrobe_panels: ["wardrobepanels", "wardrobespanels", "wardrobeandpanels", "wardrobesandpanels"],
  space_designer: ["spacedesigner"],
  ceilings: ["ceiling", "ceilings"],
  architecture: ["architecture"],
};

const PROMOTED_CATEGORY_ALIASES = {
  main_gate: ["maingate", "maingates"],
  entrance_door: ["entrancedoor", "entrancedoors"],
  room_door: ["roomdoor", "roomdoors"],
  railings: ["railing", "railings"],
  safety_grills: ["safetygrill", "safetygrills"],
  kitchen_wardrobe: ["kitchenwardrobe", "kitchenwardrobes", "kitchencabinet", "kitchencabinets"],
  clothing_wardrobe: ["clothingwardrobe", "clothingwardrobes"],
  aluminum_panel: ["aluminumpanel", "aluminumpanels", "aluminiumpanel", "aluminiumpanels", "wardrobepanel", "wardrobepanels"],
};

function normalizedRowTokens(row, fields) {
  const values = fields.flatMap((field) => {
    const value = row?.[field];
    return Array.isArray(value) ? value : [value];
  });
  return new Set(values.map(normalizedCategoryToken).filter(Boolean));
}

export function rowMatchesHomeownerPromotedCategory(row, promotedId) {
  const promoted = homeownerPromotedCategory(promotedId);
  if (!promoted) return false;

  const categoryId = String(row?.categoryId ?? "").trim();
  const normalizedCategoryId =
    promoted.categoryId === "railings_grills" && categoryId === "safety_grills"
      ? "railings_grills"
      : categoryId;
  const parentTokens = normalizedRowTokens(row, ["categoryId", "category", "categoryLabel", "tags", "tag"]);
  const promotedAliases = PROMOTED_CATEGORY_ALIASES[promoted.id] ?? [];
  const directlyMatchesPromotedCategory = promotedAliases.some((alias) => parentTokens.has(alias));
  const canonicalTag = `home_category:${promoted.id}`.toLowerCase();
  const hasCanonicalTag = [...(row?.tags ?? []), row?.tag]
    .filter(Boolean)
    .some((tag) => String(tag).trim().toLowerCase() === canonicalTag);
  const parentMatches =
    normalizedCategoryId === promoted.categoryId ||
    (CATEGORY_PARENT_ALIASES[promoted.categoryId] ?? []).some((alias) => parentTokens.has(alias)) ||
    directlyMatchesPromotedCategory ||
    hasCanonicalTag;
  if (!parentMatches) return false;
  if (!promoted.subCategoryId) return true;
  if (directlyMatchesPromotedCategory || hasCanonicalTag) return true;

  if (String(row?.subCategoryId ?? "").trim() === promoted.subCategoryId) return true;

  const subCategoryTokens = normalizedRowTokens(row, [
    "subCategoryId",
    "subCategory",
    "subCategoryLabel",
    "tags",
    "tag",
  ]);
  return promotedAliases.some((alias) => subCategoryTokens.has(alias));
}

export function homeownerPromotedCategoryForRow(row) {
  return HOMEOWNER_PROMOTED_CATEGORIES.find((category) =>
    rowMatchesHomeownerPromotedCategory(row, category.id),
  ) ?? null;
}
