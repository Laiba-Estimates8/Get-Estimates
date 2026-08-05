import test from "node:test";
import assert from "node:assert/strict";

import {
  draftCategoryDisplayTagGroups,
  hasDraftCategoryTag,
  removeManagedDraftCategoryTags,
  retainDraftTagsForCategory,
  selectedDraftCategoryTags,
  toggleDraftCategoryTag,
} from "./draftCategoryDisplayTags.js";

test("DOCX tag groups are scoped to the selected promoted category", () => {
  const gateTags = draftCategoryDisplayTagGroups("main_gate").flatMap((group) => group.options);
  const roomDoorTags = draftCategoryDisplayTagGroups("room_door").flatMap((group) => group.options);

  assert.equal(gateTags.includes("CNC Design"), true);
  assert.equal(roomDoorTags.includes("CNC Design"), false);
  assert.equal(roomDoorTags.includes("Interior French"), true);
});

test("Space Designer tags follow the selected room", () => {
  const gamingTags = draftCategoryDisplayTagGroups("space_designer", "gaming_room")
    .flatMap((group) => group.options);
  const bedroomTags = draftCategoryDisplayTagGroups("space_designer", "bedroom")
    .flatMap((group) => group.options);
  const bathroomTags = draftCategoryDisplayTagGroups("space_designer", "bathroom")
    .flatMap((group) => group.options);
  const toiletTags = draftCategoryDisplayTagGroups("space_designer", "toilet")
    .flatMap((group) => group.options);

  assert.equal(gamingTags.includes("Cyberpunk"), true);
  assert.equal(bedroomTags.includes("Cyberpunk"), false);
  assert.equal(bedroomTags.includes("Marble Flooring"), true);
  assert.equal(bathroomTags.includes("Wet room"), true);
  assert.equal(bathroomTags.includes("Powder room"), true);
  assert.equal(toiletTags.includes("Scandinavian"), true);
  assert.equal(toiletTags.includes("Powder room"), false);
});

test("category changes remove managed display tags but preserve custom and routing tags", () => {
  assert.deepEqual(
    removeManagedDraftCategoryTags(["CNC Design", "custom search", "home_category:main_gate"]),
    ["custom search", "home_category:main_gate"],
  );
});

test("save normalization keeps only display tags allowed by the active category", () => {
  assert.deepEqual(
    retainDraftTagsForCategory(["CNC Design", "Interior French", "custom search"], "main_gate"),
    ["CNC Design", "custom search"],
  );
});

test("category tag toggles are case-insensitive", () => {
  const selected = toggleDraftCategoryTag(["modern"], "Modern");
  assert.deepEqual(selected, []);
  const added = toggleDraftCategoryTag(selected, "Modern");
  assert.equal(hasDraftCategoryTag(added, "modern"), true);
});

test("display tags contain only approved choices for the active category", () => {
  assert.deepEqual(
    selectedDraftCategoryTags(
      ["sliding", "classic", "search-only phrase", "home_category:main_gate"],
      "main_gate",
    ),
    ["sliding", "classic"],
  );
});

test("ceiling tags expose the requested ceiling styles", () => {
  const ceilingTags = draftCategoryDisplayTagGroups("ceilings").flatMap((group) => group.options);

  assert.equal(ceilingTags.includes("Wood False Ceiling"), true);
  assert.equal(ceilingTags.includes("Floating Wood Ceiling"), true);
  assert.equal(ceilingTags.includes("Coffered Ceiling"), true);
  assert.equal(ceilingTags.includes("Tray Ceiling"), true);
  assert.equal(ceilingTags.includes("Geometric Ceiling"), true);
});

test("Railings and Safety Grills use separate synchronized tag lists", () => {
  const railingTags = draftCategoryDisplayTagGroups("railings").flatMap((group) => group.options);
  const grillTags = draftCategoryDisplayTagGroups("grills").flatMap((group) => group.options);

  assert.equal(railingTags.includes("Glass Terrace Railing"), true);
  assert.equal(railingTags.includes("CNC"), true);
  assert.equal(railingTags.includes("Safety Grill"), false);
  assert.equal(grillTags.includes("Safety Grill"), true);
  assert.equal(grillTags.includes("CNC Safety Grill"), true);
});
