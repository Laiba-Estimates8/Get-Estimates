import test from "node:test";
import assert from "node:assert/strict";

import { computeWindowsBudgetPkrFromBidData } from "./windowBidBudget.js";

const pricing = {
  baseInstallationFeePkr: 100,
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

test("Windows budget uses standard mesh for Sliding windows", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(pricing, bidData("sliding_window")),
    2500,
  );
});

test("Windows budget uses Zigzag Fly Mesh for Open Hinged windows", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      pricing,
      bidData("open_hinged_window"),
    ),
    4300,
  );
});

test("Windows budget never prices mesh for Fixed windows", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(pricing, bidData("fixed_window")),
    100,
  );
});

test("Windows budget applies Georgian Bar per square foot when enabled", () => {
  assert.equal(
    computeWindowsBudgetPkrFromBidData(
      pricing,
      bidData("sliding_window", true, 1),
    ),
    3100,
  );
});
