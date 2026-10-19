import assert from "node:assert/strict";
import test from "node:test";
import {materialPriceChanges} from "../material_price_changes";

test("material alerts include the material and exact old and new prices", () => {
  assert.deepEqual(materialPriceChanges({lines: [{id: "steel", label: "Steel", pricePerSqft: 100}]}, {lines: [{id: "steel", label: "Steel", pricePerSqft: 120}]}),
    [{material: "Steel", field: "lines.pricePerSqft", oldPrice: 100, newPrice: 120}]);
});
test("no-op saves, numeric strings, timestamps, active flags and reorder do not alert", () => {
  const a = {id: "steel", label: "Steel", pricePerSqft: 100, active: true};
  const b = {id: "wood", label: "Wood", pricePerSqft: 200};
  assert.deepEqual(materialPriceChanges({lines: [a, b], updatedAt: 1}, {lines: [b, {...a, pricePerSqft: "100", active: false}], updatedAt: 2}), []);
});
test("design rates include pillar additions and removals but ignore other edits", () => {
  const before = {title: "Gate", materialPricesByPillar: {automatic: 900, with_ms_pillar: 400}};
  const after = {title: "Gate", description: "new", materialPricesByPillar: {automatic: 950}};
  assert.equal(materialPriceChanges(before, after, true).length, 2);
  assert.deepEqual(materialPriceChanges(before, {...before, description: "new"}, true), []);
});
test("zero and nested legacy price edits are retained", () => {
  assert.equal(materialPriceChanges({hardwarePkrSqft: 80}, {hardwarePkrSqft: 0})[0].newPrice, 0);
  assert.equal(materialPriceChanges({upvcPricing: {single: 200}}, {upvcPricing: {single: 250}})[0].material, "upvcPricing · single");
});

test("renaming a material does not emit a price change", () => {
  assert.deepEqual(materialPriceChanges({lines: [{id: "steel", label: "Steel", pricePerSqft: 100}]}, {lines: [{id: "steel", label: "Steel renamed", pricePerSqft: 100}]}), []);
});

test("individual Georgian bar designs remain distinct within the same brand", () => {
  const a = {brandId: "chawla", designId: "grid", formulaRule: "area", pricePerSqft: 100};
  const b = {...a, designId: "diamond", pricePerSqft: 200};
  const changes = materialPriceChanges({georgianBarRateRowsV2: [a, b]}, {georgianBarRateRowsV2: [{...a, pricePerSqft: 110}, b]});
  assert.equal(changes.length, 1);
  assert.equal(changes[0].oldPrice, 100);
  assert.equal(changes[0].newPrice, 110);
});
