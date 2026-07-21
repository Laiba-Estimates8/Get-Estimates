import assert from "node:assert/strict";
import test from "node:test";
import {
  homeownerPromotedCategoryForStorage,
  homeownerPromotedCategoryForRow,
  rowMatchesHomeownerPromotedCategory,
} from "./homeownerPromotedCategories.js";

const importedClothingWardrobeDraft = {
  category: "Wardrobes and Panels",
  subCategory: "Clothing Wardrobes",
  tags: ["Wardrobes and Panels", "Clothing Wardrobes", "Arched Fluted Wardrobe Panel"],
};

test("legacy wardrobe labels match the promoted Clothing Wardrobe category", () => {
  assert.equal(
    rowMatchesHomeownerPromotedCategory(importedClothingWardrobeDraft, "clothing_wardrobe"),
    true,
  );
  assert.equal(
    homeownerPromotedCategoryForRow(importedClothingWardrobeDraft)?.id,
    "clothing_wardrobe",
  );
});

test("legacy wardrobe panel labels match Wardrobe Panels without leaking into Clothing Wardrobe", () => {
  const row = {
    categoryLabel: "Wardrobes & Panels",
    subCategoryLabel: "Aluminium Panels",
    tags: ["Wardrobe Panels"],
  };
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "aluminum_panel"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "clothing_wardrobe"), false);
});

test("canonical promoted category tags continue to match", () => {
  const row = {
    categoryId: "wardrobe_panels",
    tags: ["home_category:clothing_wardrobe"],
  };
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "clothing_wardrobe"), true);
});

test("promoted edit categories retain their Firebase parent and fixed subcategory", () => {
  const clothing = homeownerPromotedCategoryForStorage("wardrobe_panels", "clothing_wardrobe");
  assert.equal(clothing?.id, "clothing_wardrobe");
  assert.equal(clothing?.categoryId, "wardrobe_panels");
  assert.equal(clothing?.subCategoryId, "clothing_wardrobe");

  const windows = homeownerPromotedCategoryForStorage("windows", "sliding_window");
  assert.equal(windows?.id, "windows");
  assert.equal(windows?.subCategoryId, "");
});
