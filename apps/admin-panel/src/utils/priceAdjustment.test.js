import assert from "node:assert/strict";
import test from "node:test";
import { adjustNonNegativePrice } from "./priceAdjustment.js";

test("increases a price by percentage", () => {
  assert.equal(adjustNonNegativePrice(1000, "increase", "percentage", 7.5), 1075);
});

test("decreases a price by a fixed PKR amount", () => {
  assert.equal(adjustNonNegativePrice(1000, "decrease", "fixed", 125), 875);
});

test("does not allow a decrease below zero", () => {
  assert.equal(adjustNonNegativePrice(100, "decrease", "fixed", 250), 0);
});

test("rounds adjusted values to two decimal places", () => {
  assert.equal(adjustNonNegativePrice(999, "increase", "percentage", 2.5), 1023.98);
});
