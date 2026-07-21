import {
  HOMEOWNER_PROMOTED_CATEGORIES,
  rowMatchesHomeownerPromotedCategory,
} from "../data/homeownerPromotedCategories.js";

export function buildMagCategoryCoverage(rows = []) {
  const coverage = HOMEOWNER_PROMOTED_CATEGORIES.map((category) => ({
    id: category.id,
    label: category.label,
    value: 0,
  }));
  let unassigned = 0;

  rows.forEach((row) => {
    const match = coverage.find((category) =>
      rowMatchesHomeownerPromotedCategory(row, category.id),
    );
    if (match) match.value += 1;
    else unassigned += 1;
  });

  return { coverage, unassigned };
}

export function magCategoryCountSpecs() {
  return HOMEOWNER_PROMOTED_CATEGORIES.map((category) => ({
    id: category.id,
    label: category.label,
    field: category.subCategoryId ? "subCategoryId" : "categoryId",
    value: category.subCategoryId || category.categoryId,
  }));
}

export function magCategoryLabelForRow(row) {
  const match = HOMEOWNER_PROMOTED_CATEGORIES.find((category) =>
    rowMatchesHomeownerPromotedCategory(row, category.id),
  );
  return match?.label || String(row?.categoryLabel ?? row?.category ?? "Unassigned").trim() || "Unassigned";
}
