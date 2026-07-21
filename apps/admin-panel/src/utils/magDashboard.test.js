import assert from "node:assert/strict";
import test from "node:test";
import {
  buildMagCategoryCoverage,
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
