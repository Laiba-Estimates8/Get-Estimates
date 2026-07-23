import test from "node:test";
import assert from "node:assert/strict";

import {
  buildWindowDraftTags,
  parseWindowDraftOptions,
  validateWindowDraftOptions,
} from "./windowDraftMetadata.js";

test("Windows publishing requires every structured choice", () => {
  assert.deepEqual(
    validateWindowDraftOptions({
      subCategoryId: "",
      glazingAvailability: "",
      georgianBar: "",
      georgianBarDesign: "",
      panelCount: null,
      meshAvailability: "",
    }),
    ["Subcategory", "Glazing type"],
  );

  assert.deepEqual(
    validateWindowDraftOptions({
      subCategoryId: "sliding_window",
      glazingAvailability: "double",
      georgianBar: "yes",
      georgianBarDesign: "",
      panelCount: null,
      meshAvailability: "",
    }),
    ["Georgian bar style", "Number of panels", "Mesh"],
  );
});

test("Fixed windows do not require or retain panel metadata", () => {
  const options = {
    subCategoryId: "fixed_window",
    glazingAvailability: "single",
    georgianBar: "",
    georgianBarDesign: "",
    panelCount: null,
    meshAvailability: "",
  };
  assert.deepEqual(validateWindowDraftOptions(options), []);

  const tags = buildWindowDraftTags(["Panels: 4", "window_panels:4", "Custom"], options);
  assert.equal(tags.includes("Panels: 4"), false);
  assert.equal(tags.includes("window_panels:4"), false);
  assert.equal(tags.includes("window_type:fixed_window"), true);
  assert.equal(tags.some((tag) => tag.startsWith("window_mesh:")), false);
  assert.equal(tags.some((tag) => tag.startsWith("window_fly_mesh:")), false);
  assert.equal(tags.some((tag) => tag.startsWith("home_category:")), false);
  assert.equal(tags.includes("Custom"), true);
});

test("Both glazing and Georgian style produce stable homeowner tags", () => {
  const tags = buildWindowDraftTags([], {
    subCategoryId: "open_hinged_window",
    glazingAvailability: "both",
    georgianBar: "yes",
    georgianBarDesign: "grid_3x2",
    panelCount: 3,
    meshAvailability: "yes",
  });

  assert.equal(tags.includes("window_glazing:both"), true);
  assert.equal(tags.includes("Single Glaze"), true);
  assert.equal(tags.includes("Double Glaze"), true);
  assert.equal(tags.includes("georgian_bar_design:grid_3x2"), true);
  assert.equal(tags.includes("window_panels:3"), true);
  assert.equal(tags.includes("window_fly_mesh:yes"), true);
  assert.equal(tags.includes("window_mesh:yes"), false);

  assert.deepEqual(parseWindowDraftOptions(tags), {
    glazingAvailability: "both",
    georgianBar: "yes",
    georgianBarDesign: "grid_3x2",
    panelCount: 3,
    meshAvailability: "yes",
  });
});

test("Sliding windows use the standard mesh tag", () => {
  const tags = buildWindowDraftTags([], {
    subCategoryId: "sliding_window",
    glazingAvailability: "single",
    georgianBar: "",
    georgianBarDesign: "",
    panelCount: 2,
    meshAvailability: "no",
  });

  assert.equal(tags.includes("window_mesh:no"), true);
  assert.equal(tags.includes("window_fly_mesh:no"), false);
});
