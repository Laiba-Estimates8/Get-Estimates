import assert from "node:assert/strict";
import test from "node:test";
import {
  buildMagCatalogRows,
  buildMagCategoryCoverage,
  isMagCatalogRowActive,
  magCategoryCountSpecs,
  magCategoryLabelForRow,
} from "./magDashboard.js";

test("buildMagCategoryCoverage separates promoted sibling categories", () => {
  const result = buildMagCategoryCoverage([
    { categoryId: "doors_gate", subCategoryId: "main_gate" },
    { categoryId: "doors_gate", subCategoryId: "entrance_door" },
    { categoryId: "railings_grills", tags: ["home_category:safety_grills"] },
    { categoryId: "unknown" },
  ]);

  assert.equal(result.coverage.find((item) => item.id === "main_gate")?.value, 1);
  assert.equal(result.coverage.find((item) => item.id === "entrance_door")?.value, 1);
  assert.equal(result.coverage.find((item) => item.id === "safety_grills")?.value, 1);
  assert.equal(result.unassigned, 1);
});

test("buildMagCategoryCoverage recognizes direct Homeowner category labels", () => {
  const directCategoryRows = [
    ["Main Gates", "main_gate"],
    ["Entrance Doors", "entrance_door"],
    ["Room Doors", "room_door"],
    ["Windows", "windows"],
    ["Railings", "railings"],
    ["Safety Grills", "safety_grills"],
    ["Kitchen Cabinets", "kitchen_wardrobe"],
    ["Clothing Wardrobe", "clothing_wardrobe"],
    ["Wardrobe Panels", "aluminum_panel"],
    ["Space Designer", "space_designer"],
    ["Ceilings", "ceilings"],
    ["Architecture", "architecture"],
  ];
  const result = buildMagCategoryCoverage(
    directCategoryRows.map(([category]) => ({ category })),
  );

  directCategoryRows.forEach(([, id]) => {
    assert.equal(result.coverage.find((item) => item.id === id)?.value, 1);
  });
  assert.equal(result.unassigned, 0);
});

test("magCategoryLabelForRow returns the Homeowner-facing main category label", () => {
  assert.equal(
    magCategoryLabelForRow({ categoryId: "wardrobe_panels", subCategoryId: "aluminum_panel" }),
    "Wardrobe Panels",
  );
});

test("buildMagCategoryCoverage recognizes canonical category tags without parent fields", () => {
  const result = buildMagCategoryCoverage([
    { tags: ["home_category:main_gate"] },
    { tag: "home_category:clothing_wardrobe" },
  ]);

  assert.equal(result.coverage.find((item) => item.id === "main_gate")?.value, 1);
  assert.equal(result.coverage.find((item) => item.id === "clothing_wardrobe")?.value, 1);
  assert.equal(result.unassigned, 0);
});

test("magCategoryCountSpecs covers all promoted categories with their stored selector", () => {
  const specs = magCategoryCountSpecs();
  assert.equal(specs.length, 12);
  assert.deepEqual(
    specs.find((item) => item.id === "main_gate"),
    { id: "main_gate", label: "Main Gates", field: "subCategoryId", value: "main_gate" },
  );
  assert.deepEqual(
    specs.find((item) => item.id === "windows"),
    { id: "windows", label: "Windows", field: "categoryId", value: "windows" },
  );
});

test("buildMagCatalogRows uses gallery as catalog source and de-duplicates mirrored products", () => {
  const result = buildMagCatalogRows(
    [
      { id: "product-1", title: "Mirrored", categoryId: "windows", createdAtMs: 10 },
      { id: "product-2", title: "Product only", categoryId: "ceilings", createdAtMs: 20 },
    ],
    [
      { id: "gallery-1", productId: "product-1", title: "Mirrored", categoryId: "windows", createdAtMs: 30 },
      { id: "gallery-duplicate", productId: "product-1", title: "Older mirror", categoryId: "windows", createdAtMs: 25 },
      { id: "gallery-2", title: "Legacy gallery product", category: "Main Gates", createdAtMs: 40 },
    ],
  );

  assert.deepEqual(result.map((row) => row.title), [
    "Legacy gallery product",
    "Mirrored",
    "Product only",
  ]);
  assert.equal(result.filter((row) => row.title === "Mirrored").length, 1);
});

test("buildMagCatalogRows excludes non-live catalog statuses", () => {
  const result = buildMagCatalogRows([], [
    { id: "active", status: "active" },
    { id: "published", status: "published" },
    { id: "legacy-without-status" },
    { id: "draft", status: "draft" },
    { id: "archived", status: "archived" },
  ]);

  assert.deepEqual(result.map((row) => row.id), ["active", "published", "legacy-without-status"]);
  assert.equal(isMagCatalogRowActive({ status: "inactive" }), false);
});
