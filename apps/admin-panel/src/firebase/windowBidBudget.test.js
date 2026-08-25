import test from "node:test";
import assert from "node:assert/strict";

import { computeWindowsBudgetPkrFromBidData } from "./windowBidBudget.js";

const pricing = {
  baseInstallationFeePkr: 100,
  hardwarePkrSqft: 80,
  labourPkrSqft: 80,
  meshSlidingPkrSqft: 400,
  meshZigzagHingedPkrSqft: 700,
  georgianBarPkrSqft: 100,
  aluminumSectionPricesV2: [],
  aluminumColorAddonRowsV2: [],
  georgianBarRateRowsV2: [],
  glassRateRowsV2: [],
  aluminumRates: {},
  aluminumColorAddons: {},
  glassPricing: {},
};

const pricingWithSftSection = {
  ...pricing,
  aluminumSectionPricesV2: [
    {
      brandId: "chawla",
      glazing: "Single Glaze",
      gauge: "0.9mm",
      operation: "Sliding",
      formulaType: "PERIMETER",
      pricePerSqft: 100,
      active: true,
    },
  ],
};

function bidData(windowTypeId, georgianBar = false, glazingIndex = 0) {
  return {
    estimatePayload: {
      materialType: "Aluminum",
      windowEstimates: [
        {
          width: "2 ft",
          height: "3 ft",
          company: "Chawla",
          window_type_id: windowTypeId,
          glazing_index: glazingIndex,
          has_mesh: true,
          is_georgian_bar_enabled: georgianBar,
        },
      ],
    },
  };
}

test("Windows budget does not add a separate mesh rate for Sliding windows", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(pricing, bidData("sliding_window")),
    1060,
  );
});

test("Windows aluminum section prices are applied per square foot", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      pricingWithSftSection,
      bidData("sliding_window"),
    ),
    1660,
  );
});

test("Windows aluminum discount applies to the complete aluminum subtotal", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      { ...pricingWithSftSection, aluminumFrameDiscountPercent: 10 },
      bidData("sliding_window"),
    ),
    1504,
  );
});

test("Windows aluminum brand discount overrides the legacy global discount", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      {
        ...pricingWithSftSection,
        aluminumFrameDiscountPercent: 10,
        aluminumBrandDiscounts: { chawla: 25 },
      },
      bidData("sliding_window"),
    ),
    1270,
  );
});

test("Windows aluminum brand discount changes totals even without a matching frame row", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      { ...pricing, aluminumBrandDiscounts: { chawla: 25 } },
      bidData("sliding_window"),
    ),
    820,
  );
});

test("Windows budget uses Zigzag Fly Mesh for Open Hinged windows", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      pricing,
      bidData("open_hinged_window"),
    ),
    5260,
  );
});

test("Windows budget never prices mesh for Fixed windows", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(pricing, bidData("fixed_window")),
    1060,
  );
});

test("Windows budget applies Georgian Bar per square foot when enabled", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      pricing,
      bidData("sliding_window", true, 1),
    ),
    1660,
  );
});
