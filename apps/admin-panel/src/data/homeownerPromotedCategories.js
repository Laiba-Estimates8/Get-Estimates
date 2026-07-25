export const HOMEOWNER_PROMOTED_CATEGORIES = [
  {
    id: "main_gate",
    canonicalTagId: "main_gate",
    storageCategoryId: "main_gate",
    label: "Main Gates",
    categoryId: "doors_gate",
    subCategoryId: "main_gate",
  },
  {
    id: "entrance_door",
    canonicalTagId: "entrance_door",
    storageCategoryId: "entrance_door",
    label: "Entrance Doors",
    categoryId: "doors_gate",
    subCategoryId: "entrance_door",
  },
  {
    id: "room_door",
    canonicalTagId: "room_door",
    storageCategoryId: "room_door",
    label: "Room Doors",
    categoryId: "doors_gate",
    subCategoryId: "room_door",
  },
  {
    id: "windows",
    canonicalTagId: "windows",
    storageCategoryId: "windows",
    legacyCanonicalTagIds: ["windows"],
    label: "Windows",
    categoryId: "windows",
    subCategoryId: "",
  },
  {
    id: "railings",
    canonicalTagId: "railings",
    storageCategoryId: "railings",
    label: "Railings",
    categoryId: "railings_grills",
    subCategoryId: "railings",
  },
  {
    id: "safety_grills",
    canonicalTagId: "safety_grills",
    storageCategoryId: "safety_grills",
    label: "Safety Grills",
    categoryId: "railings_grills",
    subCategoryId: "safety_grills",
  },
  {
    id: "kitchen_wardrobe",
    canonicalTagId: "kitchen_cabinets",
    storageCategoryId: "kitchen_cabinets",
    legacyCanonicalTagIds: ["kitchen_wardrobe"],
    label: "Kitchen Cabinets",
    categoryId: "wardrobe_panels",
    subCategoryId: "kitchen_wardrobe",
  },
  {
    id: "clothing_wardrobe",
    canonicalTagId: "clothing_wardrobe",
    storageCategoryId: "clothing_wardrobe",
    label: "Clothing Wardrobe",
    categoryId: "wardrobe_panels",
    subCategoryId: "clothing_wardrobe",
  },
  {
    id: "aluminum_panel",
    canonicalTagId: "wardrobe_panels",
    storageCategoryId: "wardrobe_panels",
    legacyCanonicalTagIds: ["aluminum_panel"],
    label: "Wardrobe Panels",
    categoryId: "wardrobe_panels",
    subCategoryId: "aluminum_panel",
  },
  {
    id: "space_designer",
    canonicalTagId: "space_designer",
    storageCategoryId: "space_designer",
    legacyCanonicalTagIds: ["space_designer"],
    label: "Space Designer",
    categoryId: "space_designer",
    subCategoryId: "",
  },
  {
    id: "ceilings",
    canonicalTagId: "ceilings",
    storageCategoryId: "ceilings",
    legacyCanonicalTagIds: ["ceilings"],
    label: "Ceilings",
    categoryId: "ceilings",
    subCategoryId: "",
  },
  {
    id: "architecture",
    canonicalTagId: "",
    storageCategoryId: "architecture",
    legacyCanonicalTagIds: ["architecture"],
    label: "Architecture",
    categoryId: "architecture",
    subCategoryId: "",
  },
];

export function homeownerPromotedCategory(id) {
  return HOMEOWNER_PROMOTED_CATEGORIES.find((item) => item.id === id) ?? null;
}

export function homeownerPromotedCategoryForStorage(categoryId, subCategoryId = "") {
  const normalizedCategoryId = String(categoryId ?? "").trim().toLowerCase();
  const normalizedSubCategoryId = String(subCategoryId ?? "").trim().toLowerCase();
  const canonical = HOMEOWNER_PROMOTED_CATEGORIES.find(
    (item) =>
      String(item.storageCategoryId ?? item.id).toLowerCase() === normalizedCategoryId &&
      !(
        normalizedCategoryId === "wardrobe_panels" &&
        ["kitchen_wardrobe", "clothing_wardrobe", "aluminum_panel"].includes(
          normalizedSubCategoryId,
        )
      ),
  );
  if (canonical) return canonical;

  const exact = HOMEOWNER_PROMOTED_CATEGORIES.find(
    (item) =>
      item.categoryId === normalizedCategoryId &&
      item.subCategoryId === normalizedSubCategoryId,
  );
  if (exact) return exact;
  return HOMEOWNER_PROMOTED_CATEGORIES.find(
    (item) => item.categoryId === normalizedCategoryId && !item.subCategoryId,
  ) ?? null;
}

const FILTERED_STORAGE_CATEGORY_IDS = new Set([
  "windows",
  "space_designer",
  "ceilings",
  "architecture",
]);

export function homeownerCanonicalStorageFields(
  promotedId,
  { subCategoryId = "", subCategoryLabel = "" } = {},
) {
  const promoted = homeownerPromotedCategory(promotedId);
  if (!promoted) return null;
  const categoryId = promoted.storageCategoryId ?? promoted.id;
  const keepFilterSubCategory = FILTERED_STORAGE_CATEGORY_IDS.has(categoryId);
  return {
    categoryId,
    category: promoted.label,
    categoryLabel: promoted.label,
    subCategoryId: keepFilterSubCategory
      ? String(subCategoryId ?? "").trim().toLowerCase()
      : "",
    subCategory: keepFilterSubCategory
      ? String(subCategoryLabel ?? "").trim()
      : "",
    subCategoryLabel: keepFilterSubCategory
      ? String(subCategoryLabel ?? "").trim()
      : "",
  };
}

export function homeownerCanonicalCategoryTag(promotedId) {
  const canonicalTagId = homeownerPromotedCategory(promotedId)?.canonicalTagId ?? "";
  return canonicalTagId ? `home_category:${canonicalTagId}` : "";
}

function homeownerPromotedCategoryForCanonicalTagId(canonicalTagId) {
  const normalized = String(canonicalTagId ?? "").trim().toLowerCase();
  if (!normalized) return null;
  return HOMEOWNER_PROMOTED_CATEGORIES.find((item) => {
    if (String(item.canonicalTagId ?? "").toLowerCase() === normalized) return true;
    return (item.legacyCanonicalTagIds ?? []).some(
      (legacyId) => String(legacyId).toLowerCase() === normalized,
    );
  }) ?? null;
}

export function withCanonicalHomeownerCategoryTag(tags, promotedId) {
  const values = Array.isArray(tags) ? tags : tags ? [tags] : [];
  const normalized = values
    .map((tag) => String(tag ?? "").trim())
    .filter(Boolean)
    .filter((tag) => !tag.toLowerCase().startsWith("home_category:"));
  const canonicalTag = homeownerCanonicalCategoryTag(promotedId);
  if (canonicalTag) normalized.push(canonicalTag);
  return [...new Set(normalized)];
}

const STRUCTURED_FILTER_TAG_PREFIXES = [
  "window_type:",
  "wardrobe_subcat:",
  "wardrobe_flow:",
  "railings_line:",
  "space_room:",
  "ceiling_room:",
  "exterior_plot:",
];

const LEGACY_PARENT_TAG_TOKENS = new Set([
  "doorsgate",
  "doorsandgate",
  "railingsgrills",
  "railingsandgrills",
  "wardrobepanels",
  "wardrobeandpanels",
  "wardrobespanels",
  "wardrobesandpanels",
]);

export function withHomeownerCategoryContractTags(
  tags,
  { promotedId = "", categoryId = "", subCategoryId = "" } = {},
) {
  const category = String(categoryId ?? "").trim().toLowerCase();
  const subCategory = String(subCategoryId ?? "").trim().toLowerCase();
  const normalized = withCanonicalHomeownerCategoryTag(tags, promotedId).filter((tag) => {
    const lower = String(tag).trim().toLowerCase();
    return (
      !STRUCTURED_FILTER_TAG_PREFIXES.some((prefix) => lower.startsWith(prefix)) &&
      !LEGACY_PARENT_TAG_TOKENS.has(normalizedCategoryToken(tag))
    );
  });

  if (category === "windows" && subCategory) {
    normalized.push(`window_type:${subCategory}`);
  } else if (category === "space_designer" && subCategory) {
    normalized.push(`space_room:${subCategory}`);
  } else if (category === "ceilings" && subCategory) {
    normalized.push(`ceiling_room:${subCategory}`);
  } else if (category === "architecture" && subCategory) {
    normalized.push(`exterior_plot:${subCategory}`);
  }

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

  // Some imported rows have stale parent IDs but a precise product identity.
  // Resolve those strong title/description signals before trusting the stale
  // storage selector. Generic descriptive tags are handled later.
  const childTitleMatches = childPromotedIdsInText(row, ["title", "name"]);
  if (childTitleMatches.length === 1) return childTitleMatches[0] === promoted.id;

  const topLevelTitleMatches = topLevelPromotedIdsInText(row, ["title", "name"]);
  if (topLevelTitleMatches.length === 1) return topLevelTitleMatches[0] === promoted.id;

  const topLevelDescriptionMatches = topLevelPromotedIdsInDescription(row);
  if (topLevelDescriptionMatches.length === 1) {
    return topLevelDescriptionMatches[0] === promoted.id;
  }

  // Explicit structured metadata is authoritative once labels have had a chance
  // to repair known legacy imports. This prevents one stale route tag from
  // leaking a product into a sibling category.
  const storedCategory = homeownerPromotedCategoryForStorage(
    normalizedCategoryId,
    String(row?.subCategoryId ?? "").trim(),
  );
  if (storedCategory) return storedCategory.id === promoted.id;

  // Current publishing writes exactly one canonical route tag. Older rows may contain more than
  // one after their category was changed. In that case, explicit structured storage metadata is
  // authoritative; otherwise reject the ambiguous route instead of leaking into two modules.
  const canonicalPromotedIds = [...new Set(
    canonicalTags
      .map((tag) => tag.slice("home_category:".length))
      .map((id) => homeownerPromotedCategoryForCanonicalTagId(id)?.id ?? "")
      .filter(Boolean),
  )];
  if (canonicalPromotedIds.length === 1) {
    return canonicalPromotedIds[0] === promoted.id;
  }
  if (canonicalPromotedIds.length > 1) {
    return false;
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

export function canonicalizeHomeownerCatalogMetadata(metadata = {}) {
  const promoted = homeownerPromotedCategoryForRow(metadata);
  if (!promoted) return { ...metadata };

  const canonicalStorage = homeownerCanonicalStorageFields(promoted.id, {
    subCategoryId: metadata.subCategoryId,
    subCategoryLabel:
      metadata.subCategoryLabel ?? metadata.subCategory ?? "",
  });
  if (!canonicalStorage) return { ...metadata };

  const tags = withHomeownerCategoryContractTags(metadata.tags ?? metadata.tag, {
    promotedId: promoted.id,
    categoryId: canonicalStorage.categoryId,
    subCategoryId: canonicalStorage.subCategoryId,
  });
  const currentPrimaryTag = String(metadata.tag ?? "").trim();

  return {
    ...metadata,
    ...canonicalStorage,
    tags,
    tag: tags.includes(currentPrimaryTag) ? currentPrimaryTag : (tags[0] ?? ""),
  };
}
