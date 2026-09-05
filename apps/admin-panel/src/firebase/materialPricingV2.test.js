import assert from "node:assert/strict";
import test from "node:test";

import {
  aluminumColorAddonRowIdentity,
  aluminumSectionRowIdentity,
  updateEquivalentAluminumRows,
} from "./materialPricingV2.js";

test("shared section updates fan out across brands but not to other sections", () => {
  const target = {
    brandId: "chawla",
    glazing: "Single Glaze",
    gauge: "0.9mm",
    operation: "Sliding",
    sectionName: "DC26",
    sectionRole: "Outer/track section",
    formulaRule: "2*Width",
    formulaType: "WIDTH_2",
    panelConfiguration: null,
    requiresUserInput: false,
    pricePerSqft: 100,
  };
  const rows = [
    target,
    { ...target, brandId: "pak_altech", brand: "PAK - Altech", pricePerSqft: 125 },
    { ...target, brandId: "prime", sectionName: "DC30", pricePerSqft: 300 },
  ];

  const updated = updateEquivalentAluminumRows(
    rows,
    target,
    { pricePerSqft: 150 },
    aluminumSectionRowIdentity,
  );

  assert.deepEqual(updated.map((row) => row.pricePerSqft), [150, 150, 300]);
  assert.equal(updated[1].brandId, "pak_altech");
});

test("shared color addon updates fan out across brands but preserve metadata", () => {
  const target = {
    brandId: "chawla",
    addonId: "black",
    frameColorAddOn: "Black",
    addonType: "Standard Color",
    priceType: "PER_SFT",
    priceValue: 20,
  };
  const rows = [
    target,
    { ...target, brandId: "prime", brand: "Prime", priceValue: 30 },
    { ...target, brandId: "prime", addonId: "white", frameColorAddOn: "White", priceValue: 0 },
  ];

  const updated = updateEquivalentAluminumRows(
    rows,
    target,
    { priceValue: 45, active: false },
    aluminumColorAddonRowIdentity,
  );

  assert.deepEqual(updated.map((row) => row.priceValue), [45, 45, 0]);
  assert.deepEqual(updated.map((row) => row.active), [false, false, undefined]);
  assert.equal(updated[1].brandId, "prime");
});
