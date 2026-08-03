export const SUBCATEGORY_REQUIRED_CATEGORY_IDS = Object.freeze([
  "space_designer",
  "architecture",
  "ceilings",
  "windows",
]);

const SUBCATEGORY_REQUIRED_CATEGORY_SET = new Set(SUBCATEGORY_REQUIRED_CATEGORY_IDS);

function normalizeDraftPublishValue(value) {
  return String(value ?? "").trim().toLowerCase();
}

export function draftCategoryRequiresSubcategory(categoryId) {
  return SUBCATEGORY_REQUIRED_CATEGORY_SET.has(normalizeDraftPublishValue(categoryId));
}

export function validateDraftPublishSubcategory({ categoryId, subCategoryId } = {}) {
  if (!draftCategoryRequiresSubcategory(categoryId)) return [];
  return normalizeDraftPublishValue(subCategoryId) ? [] : ["Subcategory"];
}
