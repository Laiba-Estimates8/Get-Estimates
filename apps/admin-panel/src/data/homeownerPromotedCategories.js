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

export function withCanonicalHomeownerCategoryTag(tags, promotedId) {
  const promoted = homeownerPromotedCategory(promotedId);
  const values = Array.isArray(tags) ? tags : tags ? [tags] : [];
  const normalized = values
    .map((tag) => String(tag ?? "").trim())
    .filter(Boolean)
    .filter((tag) => !tag.toLowerCase().startsWith("home_category:"));
  if (promoted) normalized.push(`home_category:${promoted.id}`);
  return [...new Set(normalized)];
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

function promotedSiblings(promoted) {
  return HOMEOWNER_PROMOTED_CATEGORIES.filter(
    (candidate) => candidate.categoryId === promoted.categoryId && candidate.subCategoryId,
  );
}

function promotedIdsInText(row, fields, siblings) {
  const text = fields
    .map((field) => row?.[field])
    .filter(Boolean)
    .map(normalizedCategoryToken)
    .join(" ");
  if (!text) return [];

  return siblings
    .filter((candidate) =>
      (PROMOTED_CATEGORY_ALIASES[candidate.id] ?? []).some((alias) => text.includes(alias)),
    )
    .map((candidate) => candidate.id);
}

function promotedIdsInTags(tagTokens, siblings) {
  return siblings
    .filter((candidate) =>
      (PROMOTED_CATEGORY_ALIASES[candidate.id] ?? []).some((alias) => tagTokens.has(alias)),
    )
    .map((candidate) => candidate.id);
}

function topLevelPromotedCategories() {
  return HOMEOWNER_PROMOTED_CATEGORIES.filter((candidate) => !candidate.subCategoryId);
}

function topLevelAliases(candidate) {
  return [
    normalizedCategoryToken(candidate.id),
    normalizedCategoryToken(candidate.label),
    ...(CATEGORY_PARENT_ALIASES[candidate.categoryId] ?? []),
  ];
}

function topLevelPromotedIdsInTokens(tokens) {
  return topLevelPromotedCategories()
    .filter((candidate) => topLevelAliases(candidate).some((alias) => tokens.has(alias)))
    .map((candidate) => candidate.id);
}

function topLevelPromotedIdsInText(row, fields) {
  const text = fields
    .map((field) => row?.[field])
    .filter(Boolean)
    .map(normalizedCategoryToken)
    .join(" ");
  if (!text) return [];

  const spaceDesignerAliases = topLevelAliases(homeownerPromotedCategory("space_designer"));
  if (spaceDesignerAliases.some((alias) => text.includes(alias))) return ["space_designer"];

  return topLevelPromotedCategories()
    .filter((candidate) => candidate.id !== "architecture")
    .filter((candidate) => topLevelAliases(candidate).some((alias) => text.includes(alias)))
    .map((candidate) => candidate.id);
}

function topLevelPromotedIdsInDescription(row) {
  const text = [row?.description, row?.descriptionText, row?.descriptionHtml]
    .filter(Boolean)
    .map(normalizedCategoryToken)
    .join(" ");
  if (!text) return [];

  const spaceDesignerAliases = topLevelAliases(homeownerPromotedCategory("space_designer"));
  if (spaceDesignerAliases.some((alias) => text.includes(alias))) return ["space_designer"];
  if (
    text.includes("architecturedesign") ||
    text.includes("exampleofarchitecture") ||
    text.includes("architecturecategory")
  ) {
    return ["architecture"];
  }
  return [];
}

function childPromotedIdsInTokens(tokens) {
  return HOMEOWNER_PROMOTED_CATEGORIES
    .filter((candidate) => candidate.subCategoryId)
    .filter((candidate) =>
      (PROMOTED_CATEGORY_ALIASES[candidate.id] ?? []).some((alias) => tokens.has(alias)),
    )
    .map((candidate) => candidate.id);
}

function childPromotedIdsInText(row, fields) {
  const text = fields
    .map((field) => row?.[field])
    .filter(Boolean)
    .map(normalizedCategoryToken)
    .join(" ");
  if (!text) return [];

  return HOMEOWNER_PROMOTED_CATEGORIES
    .filter((candidate) => candidate.subCategoryId)
    .filter((candidate) =>
      (PROMOTED_CATEGORY_ALIASES[candidate.id] ?? []).some((alias) => text.includes(alias)),
    )
    .map((candidate) => candidate.id);
}

export function rowMatchesHomeownerPromotedCategory(row, promotedId) {
  const promoted = homeownerPromotedCategory(promotedId);
  if (!promoted) return false;

  const categoryId = String(row?.categoryId ?? "").trim();
  const normalizedCategoryId =
    promoted.categoryId === "railings_grills" && categoryId === "safety_grills"
      ? "railings_grills"
      : categoryId;
  const parentTokens = normalizedRowTokens(row, ["categoryId", "category", "categoryLabel"]);
  const parentLabelTokens = normalizedRowTokens(row, ["category", "categoryLabel"]);
  const subCategoryTokens = normalizedRowTokens(row, [
    "subCategoryId",
    "subCategory",
    "subCategoryLabel",
  ]);
  const subCategoryLabelTokens = normalizedRowTokens(row, ["subCategory", "subCategoryLabel"]);
  const fallbackTagTokens = normalizedRowTokens(row, ["tags", "tag"]);
  const promotedAliases = PROMOTED_CATEGORY_ALIASES[promoted.id] ?? [];
  const directlyMatchesPromotedParent = promotedAliases.some((alias) => parentLabelTokens.has(alias));
  const directlyMatchesPromotedSubcategory = promotedAliases.some((alias) => subCategoryTokens.has(alias));
  const canonicalTag = `home_category:${promoted.id}`.toLowerCase();
  const rawTags = Array.isArray(row?.tags) ? row.tags : row?.tags ? [row.tags] : [];
  const canonicalTags = [...rawTags, row?.tag]
    .filter(Boolean)
    .map((tag) => String(tag).trim().toLowerCase())
    .filter((tag) => tag.startsWith("home_category:"));

  const topLevelLabelMatches = topLevelPromotedIdsInTokens(parentLabelTokens);
  const childSubCategoryLabelMatches = childPromotedIdsInTokens(subCategoryLabelTokens);
  if (childSubCategoryLabelMatches.length > 0) {
    return childSubCategoryLabelMatches.length === 1 && childSubCategoryLabelMatches[0] === promoted.id;
  }

  if (!promoted.subCategoryId && topLevelLabelMatches.length > 0) {
    return topLevelLabelMatches.length === 1 && topLevelLabelMatches[0] === promoted.id;
  }

  // Current publishing writes exactly one canonical route tag. Older rows may contain more than
  // one after their category was changed. In that case, explicit structured storage metadata is
  // authoritative; otherwise reject the ambiguous route instead of leaking into two modules.
  const canonicalPromotedIds = [...new Set(
    canonicalTags
      .map((tag) => tag.slice("home_category:".length))
      .filter((id) => homeownerPromotedCategory(id)),
  )];
  if (canonicalPromotedIds.length === 1) {
    return canonicalTag === `home_category:${canonicalPromotedIds[0]}`;
  }
  if (canonicalPromotedIds.length > 1) {
    const storedCategory = homeownerPromotedCategoryForStorage(
      normalizedCategoryId,
      String(row?.subCategoryId ?? "").trim(),
    );
    if (storedCategory) return storedCategory.id === promoted.id;
    return false;
  }

  const childTitleMatches = childPromotedIdsInText(row, ["title", "name"]);
  if (childTitleMatches.length === 1) return childTitleMatches[0] === promoted.id;

  const topLevelTitleMatches = topLevelPromotedIdsInText(row, ["title", "name"]);
  if (topLevelTitleMatches.length === 1) return topLevelTitleMatches[0] === promoted.id;

  const topLevelDescriptionMatches = topLevelPromotedIdsInDescription(row);
  if (topLevelDescriptionMatches.length === 1) {
    return topLevelDescriptionMatches[0] === promoted.id;
  }

  const parentMatches =
    normalizedCategoryId === promoted.categoryId ||
    (CATEGORY_PARENT_ALIASES[promoted.categoryId] ?? []).some((alias) => parentTokens.has(alias)) ||
    directlyMatchesPromotedParent ||
    directlyMatchesPromotedSubcategory;
  if (!parentMatches) return false;
  if (!promoted.subCategoryId) {
    const topLevelTagMatches = topLevelPromotedIdsInTokens(fallbackTagTokens);
    if (topLevelTagMatches.length > 0) {
      return topLevelTagMatches.length === 1 && topLevelTagMatches[0] === promoted.id;
    }
    return true;
  }
  if (directlyMatchesPromotedParent) return true;

  const siblings = promotedSiblings(promoted);
  const subCategoryLabelMatches = promotedIdsInTags(subCategoryLabelTokens, siblings);
  if (subCategoryLabelMatches.length > 0) {
    return subCategoryLabelMatches.length === 1 && subCategoryLabelMatches[0] === promoted.id;
  }
  if (directlyMatchesPromotedSubcategory) return true;

  if (String(row?.subCategoryId ?? "").trim() === promoted.subCategoryId) return true;
  if (subCategoryTokens.size > 0) return false;

  const titleMatches = promotedIdsInText(row, ["title", "name"], siblings);
  if (titleMatches.length === 1) return titleMatches[0] === promoted.id;

  const descriptionMatches = promotedIdsInText(
    row,
    ["description", "descriptionText", "descriptionHtml"],
    siblings,
  );
  if (descriptionMatches.length === 1) return descriptionMatches[0] === promoted.id;

  const tagMatches = promotedIdsInTags(fallbackTagTokens, siblings);
  return tagMatches.length === 1 && tagMatches[0] === promoted.id;
}

export function homeownerPromotedCategoryForRow(row) {
  return HOMEOWNER_PROMOTED_CATEGORIES.find((category) =>
    rowMatchesHomeownerPromotedCategory(row, category.id),
  ) ?? null;
}
