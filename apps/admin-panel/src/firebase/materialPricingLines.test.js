import assert from "node:assert/strict";
import test from "node:test";

import {
  mergeMaterialPricingLines,
  SIMPLE_CATEGORY_PRICING_LINES,
} from "./materialPricingV2.js";

test("required estimate categories always have compatibility rates", () => {
  const merged = mergeMaterialPricingLines([]);
  assert.deepEqual(
    merged.map((row) => row.id),
    SIMPLE_CATEGORY_PRICING_LINES.map((row) => row.id),
  );
});

test("wardrobe panels are priced per product outside Material V2", () => {
  assert.equal(
    SIMPLE_CATEGORY_PRICING_LINES.some((row) => row.id === "wardrobe_panels.aluminum"),
    false,
  );
});

test("legacy railings rate seeds promoted Railings and Safety Grills lines", () => {
  const merged = mergeMaterialPricingLines([
    {
      id: "railings_grills.default",
      label: "Legacy",
      pricePerSqft: 3456,
    },
  ]);
  assert.equal(merged.find((row) => row.id === "railings.default")?.pricePerSqft, 3456);
  assert.equal(merged.find((row) => row.id === "safety_grills.default")?.pricePerSqft, 3456);
});

test("explicit promoted rates remain independent", () => {
  const merged = mergeMaterialPricingLines([
    { id: "railings.default", label: "Railings", pricePerSqft: 4100 },
    { id: "safety_grills.default", label: "Safety Grills", pricePerSqft: 2900 },
  ]);
  assert.equal(merged.find((row) => row.id === "railings.default")?.pricePerSqft, 4100);
  assert.equal(merged.find((row) => row.id === "safety_grills.default")?.pricePerSqft, 2900);
});
