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

export function isMagCatalogRowActive(row) {
  const status = String(row?.status ?? "active").trim().toLowerCase();
  return ![
    "archived",
    "deleted",
    "disabled",
    "inactive",
    "rejected",
    "draft",
  ].includes(status);
}

export function buildMagCatalogRows(products = [], gallery = []) {
  const seenGalleryProductIds = new Set();
  const normalizedGallery = gallery
    .map((row) => ({
      ...row,
      sourceCollection: row?.sourceCollection || "inspiration_gallery",
      sourceDocId: row?.sourceDocId || row?.id || "",
    }))
    .sort((a, b) => Number(b?.createdAtMs || 0) - Number(a?.createdAtMs || 0))
    .filter((row) => {
      const productId = String(row?.productId ?? "").trim();
      if (!productId) return true;
      if (seenGalleryProductIds.has(productId)) return false;
      seenGalleryProductIds.add(productId);
      return true;
    });
  const mirroredProductIds = new Set(
    normalizedGallery
      .map((row) => String(row?.productId ?? "").trim())
      .filter(Boolean),
  );
  const unmirroredProducts = products
    .filter((row) => {
      const productId = String(row?.sourceDocId ?? row?.id ?? "").trim();
      return productId && !mirroredProductIds.has(productId);
    })
    .map((row) => ({
      ...row,
      sourceCollection: row?.sourceCollection || "products",
      sourceDocId: row?.sourceDocId || row?.id || "",
    }));

  return [...normalizedGallery, ...unmirroredProducts]
    .filter(isMagCatalogRowActive)
    .sort((a, b) => Number(b?.createdAtMs || 0) - Number(a?.createdAtMs || 0));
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
