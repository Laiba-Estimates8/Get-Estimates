import assert from "node:assert/strict";
import test from "node:test";
import {
  canonicalizeHomeownerCatalogMetadata,
  homeownerCanonicalStorageFields,
  homeownerPromotedCategoryForStorage,
  homeownerPromotedCategoryForRow,
  rowMatchesHomeownerPromotedCategory,
  withCanonicalHomeownerCategoryTag,
  withHomeownerCategoryContractTags,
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

test("Kitchen Wardrobe labels override a stale Wardrobe Panels subcategory ID", () => {
  const row = {
    categoryId: "wardrobe_panels",
    category: "Wardrobe & Panels",
    subCategoryId: "aluminum_panel",
    subCategory: "Kitchen Wardrobe",
    title: "The Modular Kitchen",
    tags: ["Wardrobes and Panels", "Kitchen Cabinets", "Kitchen Wardrobes"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "kitchen_wardrobe"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "aluminum_panel"), false);
});

test("canonical promoted category tags match only when direct metadata is absent", () => {
  const row = {
    categoryId: "",
    tags: ["home_category:clothing_wardrobe"],
  };
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "clothing_wardrobe"), true);
});

test("direct category metadata cannot be overridden by a conflicting route tag", () => {
  const row = {
    categoryId: "wardrobe_panels",
    tags: ["home_category:clothing_wardrobe"],
  };
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "aluminum_panel"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "clothing_wardrobe"), false);
});

test("structured Wardrobe Panels metadata resolves conflicting canonical route tags", () => {
  const row = {
    categoryId: "wardrobe_panels",
    category: "Wardrobe & Panels",
    subCategoryId: "aluminum_panel",
    subCategory: "Aluminum Panel",
    tags: [
      "Clothing Wardrobes",
      "Wardrobe Panels",
      "home_category:clothing_wardrobe",
      "home_category:wardrobe_panels",
    ],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "aluminum_panel"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "clothing_wardrobe"), false);
  assert.equal(homeownerPromotedCategoryForRow(row)?.id, "aluminum_panel");
});

test("canonical tag normalization removes stale homeowner routes", () => {
  assert.deepEqual(
    withCanonicalHomeownerCategoryTag(
      ["Wardrobe Panels", "home_category:clothing_wardrobe", "home_category:aluminum_panel"],
      "aluminum_panel",
    ),
    ["Wardrobe Panels", "home_category:wardrobe_panels"],
  );
});

test("Kitchen Cabinets uses its public canonical tag while preserving the storage route", () => {
  assert.deepEqual(
    withCanonicalHomeownerCategoryTag(
      ["Kitchen Cabinets", "home_category:kitchen_wardrobe"],
      "kitchen_wardrobe",
    ),
    ["Kitchen Cabinets", "home_category:kitchen_cabinets"],
  );
  assert.equal(
    homeownerPromotedCategoryForStorage("wardrobe_panels", "kitchen_wardrobe")?.id,
    "kitchen_wardrobe",
  );
});

test("top-level Homeowner categories retain canonical and structured tags", () => {
  assert.deepEqual(
    withCanonicalHomeownerCategoryTag(
      ["Windows", "window_type:sliding_window", "home_category:windows"],
      "windows",
    ),
    ["Windows", "window_type:sliding_window", "home_category:windows"],
  );
});

test("structured filter tags replace stale namespaces and grouped parent labels", () => {
  assert.deepEqual(
    withHomeownerCategoryContractTags(
      [
        "Space Designer",
        "Doors & Gate",
        "Railings & Grills",
        "Wardrobes and Panels",
        "wardrobe_subcat:aluminum_panel",
        "space_room:kitchen",
        "ceiling_room:bedroom",
        "home_category:space_designer",
      ],
      {
        promotedId: "ceilings",
        categoryId: "ceilings",
        subCategoryId: "living_room",
      },
    ),
    [
      "Space Designer",
      "home_category:ceilings",
      "ceiling_room:living_room",
    ],
  );
});

test("explicit Main Gate metadata is not overridden by an Entrance Door search tag", () => {
  const row = {
    categoryId: "doors_gate",
    category: "Doors & Gate",
    subCategoryId: "main_gate",
    subCategory: "Main Gate",
    tags: ["Main Gate", "Entrance Door", "Steel Gate"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "main_gate"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "entrance_door"), false);
});

test("products from another explicit parent category cannot leak through descriptive tags", () => {
  const row = {
    categoryId: "architecture",
    category: "Architecture",
    subCategoryId: "5_marla",
    subCategory: "5 Marla",
    tags: ["Entrance Door", "Front Facade"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "entrance_door"), false);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "architecture"), true);
});

test("Architecture products cannot leak into Windows through a Windows search tag", () => {
  const row = {
    categoryId: "architecture",
    category: "Architecture",
    subCategoryId: "10_marla",
    subCategory: "10 Marla",
    title: "Mediterranean Ivory Villa",
    tags: ["Architecture", "Windows", "Villa Design", "Residential Elevation"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "windows"), false);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "architecture"), true);
});

test("Space Designer identity overrides stale Architecture metadata", () => {
  const row = {
    categoryId: "architecture",
    category: "",
    title: "Aqua Palace Restaurant",
    description: "A premium example of Space Designer restaurant architecture with high ceilings and large windows.",
    tags: ["Space Designer", "Restaurants", "Architecture", "Modern Interior"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "space_designer"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "architecture"), false);
});

test("visible Space Designer category excludes products from Architecture", () => {
  const row = {
    categoryId: "architecture",
    category: "Space Designer",
    subCategory: "Living Room",
    title: "Modern Rustic Double-Height Living Room",
    tags: ["Space Designer", "Architecture"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "space_designer"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "architecture"), false);
});

test("descriptive architecture wording cannot classify a Main Gate as Architecture", () => {
  const row = {
    categoryId: "doors_gate",
    category: "Doors & Gate",
    subCategoryId: "main_gate",
    subCategory: "Main Gate",
    title: "Classic Black Arched Estate Gate",
    description: "A premium gate with architectural scrollwork.",
    tags: ["Main Gate", "Architecture"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "main_gate"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "architecture"), false);
});

test("Railing identity overrides stale Architecture metadata", () => {
  const row = {
    categoryId: "architecture",
    category: "",
    title: "Panorama Frame Glass Balcony Railing",
    description: "A premium addition to the Railings & Grills collection.",
    tags: ["Railings & Grills", "Railings", "Glass Railing", "Architecture"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "railings"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "architecture"), false);
});

test("explicit Architecture design identity overrides a stale Railing parent ID", () => {
  const row = {
    categoryId: "railings_grills",
    category: "",
    subCategoryId: "railings",
    subCategory: "",
    title: "Serenova Estate",
    description: "A prime example of contemporary Architecture design for a luxury residence.",
    tags: ["Architecture", "Railings"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "architecture"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "railings"), false);
});

test("ordinary tags remain a fallback for legacy rows without subcategory metadata", () => {
  const row = {
    categoryId: "doors_gate",
    category: "Doors & Gate",
    tags: ["Entrance Door"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "entrance_door"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "main_gate"), false);
});

test("legacy Entrance Door products do not leak into Main Gates through conflicting tags", () => {
  const row = {
    categoryId: "doors_gate",
    category: "Doors & Gate",
    title: "Modern Heritage Entrance Door",
    description: "A premium entrance door for luxury homes.",
    tags: ["Doors & Gate", "Entrance Door", "Main Gate", "Luxury Interior"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "entrance_door"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "main_gate"), false);
});

test("legacy Main Gate descriptions resolve conflicting door tags to Main Gates", () => {
  const row = {
    categoryId: "doors_gate",
    category: "Doors & Gate",
    title: "Royal Arc Gate",
    description: "This premium Main Gate provides a grand entrance.",
    tags: ["Doors & Gate", "Main Gate", "Entrance Door"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "main_gate"), true);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "entrance_door"), false);
});

test("conflicting legacy tags without product identity do not match two categories", () => {
  const row = {
    categoryId: "doors_gate",
    category: "Doors & Gate",
    title: "Heritage Collection",
    tags: ["Main Gate", "Entrance Door"],
  };

  assert.equal(rowMatchesHomeownerPromotedCategory(row, "main_gate"), false);
  assert.equal(rowMatchesHomeownerPromotedCategory(row, "entrance_door"), false);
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

test("new storage uses direct Homeowner categories without grouped parents", () => {
  assert.deepEqual(homeownerCanonicalStorageFields("main_gate"), {
    categoryId: "main_gate",
    category: "Main Gates",
    categoryLabel: "Main Gates",
    subCategoryId: "",
    subCategory: "",
    subCategoryLabel: "",
  });
  assert.deepEqual(homeownerCanonicalStorageFields("kitchen_wardrobe"), {
    categoryId: "kitchen_cabinets",
    category: "Kitchen Cabinets",
    categoryLabel: "Kitchen Cabinets",
    subCategoryId: "",
    subCategory: "",
    subCategoryLabel: "",
  });
  assert.deepEqual(
    homeownerCanonicalStorageFields("windows", {
      subCategoryId: "sliding_window",
      subCategoryLabel: "Sliding Window",
    }),
    {
      categoryId: "windows",
      category: "Windows",
      categoryLabel: "Windows",
      subCategoryId: "sliding_window",
      subCategory: "Sliding Window",
      subCategoryLabel: "Sliding Window",
    },
  );
});

test("direct storage categories resolve before legacy grouped compatibility", () => {
  assert.equal(homeownerPromotedCategoryForStorage("main_gate")?.id, "main_gate");
  assert.equal(
    homeownerPromotedCategoryForStorage("kitchen_cabinets")?.id,
    "kitchen_wardrobe",
  );
  assert.equal(
    homeownerPromotedCategoryForStorage("wardrobe_panels")?.id,
    "aluminum_panel",
  );
  assert.equal(
    homeownerPromotedCategoryForStorage(
      "wardrobe_panels",
      "clothing_wardrobe",
    )?.id,
    "clothing_wardrobe",
  );
});

test("upload metadata is canonicalized at the service boundary", () => {
  assert.deepEqual(
    canonicalizeHomeownerCatalogMetadata({
      title: "Estate Gate",
      categoryId: "doors_gate",
      category: "Doors & Gate",
      subCategoryId: "main_gate",
      subCategory: "Main Gate",
      tag: "Doors & Gate",
      tags: [
        "Doors & Gate",
        "Main Gate",
        "home_category:entrance_door",
      ],
    }),
    {
      title: "Estate Gate",
      categoryId: "main_gate",
      category: "Main Gates",
      categoryLabel: "Main Gates",
      subCategoryId: "",
      subCategory: "",
      subCategoryLabel: "",
      tag: "Main Gate",
      tags: ["Main Gate", "home_category:main_gate"],
    },
  );
});

test("direct category metadata repairs a conflicting uploader tag", () => {
  const metadata = canonicalizeHomeownerCatalogMetadata({
    categoryId: "wardrobe_panels",
    category: "Wardrobe Panels",
    tags: [
      "Wardrobe Panels",
      "home_category:clothing_wardrobe",
      "wardrobe_subcat:clothing_wardrobe",
    ],
  });

  assert.equal(metadata.categoryId, "wardrobe_panels");
  assert.equal(metadata.subCategoryId, "");
  assert.deepEqual(metadata.tags, ["home_category:wardrobe_panels"]);
});

test("Architecture uploads keep their plot filter without a home category tag", () => {
  const metadata = canonicalizeHomeownerCatalogMetadata({
    categoryId: "architecture",
    category: "Architecture",
    subCategoryId: "10_marla",
    subCategory: "10 Marla",
    tags: ["Architecture", "home_category:windows", "exterior_plot:5_marla"],
  });

  assert.equal(metadata.categoryId, "architecture");
  assert.equal(metadata.subCategoryId, "10_marla");
  assert.deepEqual(metadata.tags, ["Architecture", "exterior_plot:10_marla"]);
});
