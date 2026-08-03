import test from "node:test";
import assert from "node:assert/strict";

import {
  draftCategoryRequiresSubcategory,
  validateDraftPublishSubcategory,
} from "./draftPublishValidation.js";

test("requires a subcategory for each filtered inspiration category", () => {
  for (const categoryId of ["space_designer", "architecture", "ceilings", "windows"]) {
    assert.equal(draftCategoryRequiresSubcategory(categoryId), true);
    assert.deepEqual(
      validateDraftPublishSubcategory({ categoryId, subCategoryId: "" }),
      ["Subcategory"],
    );
  }
});

test("accepts required categories after a subcategory is selected", () => {
  assert.deepEqual(
    validateDraftPublishSubcategory({ categoryId: "ceilings", subCategoryId: "false_ceiling" }),
    [],
  );
});

test("does not require a subcategory for categories with a built-in classification", () => {
  assert.equal(draftCategoryRequiresSubcategory("main_gate"), false);
  assert.deepEqual(
    validateDraftPublishSubcategory({ categoryId: "main_gate", subCategoryId: "" }),
    [],
  );
});
