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

export function rowMatchesHomeownerPromotedCategory(row, promotedId) {
  const promoted = homeownerPromotedCategory(promotedId);
  if (!promoted) return false;

  const categoryId = String(row?.categoryId ?? "").trim();
  const normalizedCategoryId =
    promoted.categoryId === "railings_grills" && categoryId === "safety_grills"
      ? "railings_grills"
      : categoryId;
  if (normalizedCategoryId !== promoted.categoryId) return false;
  if (!promoted.subCategoryId) return true;

  if (String(row?.subCategoryId ?? "").trim() === promoted.subCategoryId) return true;
  const canonicalTag = `home_category:${promoted.id}`.toLowerCase();
  return [...(row?.tags ?? []), row?.tag]
    .filter(Boolean)
    .some((tag) => String(tag).trim().toLowerCase() === canonicalTag);
}
