#!/usr/bin/env node

import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const read = (relativePath) => fs.readFileSync(path.join(root, relativePath), "utf8");
const contract = JSON.parse(read("contracts/homeowner-production-contract.json"));
const expected = contract.categories.map(({ id, label, categoryId, subCategoryId }) => ({
  id,
  label,
  categoryId,
  subCategoryId,
}));

assert.equal(expected.length, contract.visibleCategoryCount, "Contract category count is inconsistent");
assert.equal(new Set(expected.map((item) => item.id)).size, expected.length, "Contract category ids must be unique");

const adminSource = read("apps/admin-panel/src/data/homeownerPromotedCategories.js");
const adminBlock = adminSource.match(/HOMEOWNER_PROMOTED_CATEGORIES\s*=\s*\[([\s\S]*?)\n\];/)?.[1];
assert.ok(adminBlock, "Unable to read admin homeowner categories");
const adminCategories = [...adminBlock.matchAll(
  /\{\s*id:\s*"([^"]+)",\s*label:\s*"([^"]+)",\s*categoryId:\s*"([^"]+)",\s*subCategoryId:\s*"([^"]*)"\s*\}/g,
)].map((match) => ({
  id: match[1],
  label: match[2],
  categoryId: match[3],
  subCategoryId: match[4],
}));
assert.deepEqual(adminCategories, expected, "Admin category taxonomy drifted from the production contract");

const dartSource = read("apps/homeowner-app/lib/shared/models/home_owner_category_map.dart");
const mainList = dartSource.match(
  /homeownerMainCategories\s*=\s*<HomeOwnerCategoryItem>\[([\s\S]*?)\n\s*\];/,
)?.[1];
assert.ok(mainList, "Unable to read homeowner main category list");
const dartSymbols = [...mainList.matchAll(/^\s*([A-Za-z][A-Za-z0-9]*),\s*$/gm)].map((match) => match[1]);
assert.equal(dartSymbols.length, expected.length, "Homeowner app must expose exactly 12 categories");

const expectedDartSymbols = [
  "mainGate",
  "entranceDoor",
  "roomDoor",
  "windowsMain",
  "railingsSub",
  "safetyGrillsSub",
  "kitchenWardrobe",
  "clothingWardrobe",
  "aluminumPanel",
  "spaceDesignerMain",
  "ceilingsMain",
  "homeThirdRowArchitecture",
];
assert.deepEqual(dartSymbols, expectedDartSymbols, "Homeowner category order drifted");

const expectedDartItems = expectedDartSymbols.map((symbol, index) => ({
  symbol,
  id: expected[index].id,
  label: expected[index].label,
}));
for (const item of expectedDartItems) {
  const itemBlock = dartSource.match(
    new RegExp(
      `static const ${item.symbol}\\s*=\\s*HomeOwnerCategoryItem\\(([\\s\\S]*?)\\n\\s*\\);`,
    ),
  )?.[1];
  assert.ok(itemBlock, `Unable to read homeowner category ${item.symbol}`);
  assert.match(itemBlock, new RegExp(`id:\\s*'${item.id}'`));
  assert.match(itemBlock, new RegExp(`label:\\s*'${item.label}'`));
}

assert.match(dartSource, /'version':\s*11/);
assert.match(dartSource, /'materialType':\s*\['Aluminum'\]/);
assert.doesNotMatch(
  dartSource.match(/'window_estimate':\s*\{([\s\S]*?)\n\s*\},\n\s*'main_gate'/)?.[1] ?? "",
  /upvc|uPVC|frameWidth/,
  "Active homeowner Windows contract must remain Aluminum-only without frameWidth",
);
for (const design of contract.windows.georgianBarDesigns) {
  assert.ok(dartSource.includes(`'${design}'`), `Missing Georgian bar design ${design}`);
}

const pricingPage = read("apps/admin-panel/src/pages/PricingsPage.jsx");
assert.doesNotMatch(pricingPage, /\{\s*id:\s*"upvc",\s*label:\s*"uPVC"\s*\}/);
assert.doesNotMatch(pricingPage, /activeTab\s*===\s*"upvc"/);

const managePricingPage = read("apps/admin-panel/src/pages/InspirationGalleryManagePage.jsx");
for (const excludedId of ["kitchen_wardrobe", "clothing_wardrobe", "space_designer", "architecture", "windows"]) {
  assert.ok(
    managePricingPage.includes(`"${excludedId}"`),
    `Manage-pricing eligibility must explicitly account for ${excludedId}`,
  );
}

console.log(`Cross-app homeowner contract passed (${expected.length} categories, version ${contract.version}).`);
