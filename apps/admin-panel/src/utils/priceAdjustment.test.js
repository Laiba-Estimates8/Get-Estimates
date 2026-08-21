import assert from "node:assert/strict";
import test from "node:test";
import { adjustNonNegativePrice, adjustRowsByTotal } from "./priceAdjustment.js";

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

test("applies a fixed adjustment once to the selected total", () => {
  const rows = adjustRowsByTotal(
    [{ price: 100 }, { price: 300 }],
    { priceField: "price", fallbackField: "sourcePrice" },
    { direction: "increase", mode: "fixed", amount: 100 },
  );
  assert.deepEqual(rows.map((row) => row.price), [125, 375]);
});

test("keeps the selected total exact after a percentage adjustment", () => {
  const rows = adjustRowsByTotal(
    [{ price: 100 }, { price: 300 }],
    { priceField: "price", fallbackField: "sourcePrice" },
    { direction: "increase", mode: "percentage", amount: 10 },
  );
  assert.equal(rows.reduce((sum, row) => sum + row.price, 0), 440);
});

test("a negative percentage produces a discount", () => {
  const rows = adjustRowsByTotal(
    [{ price: 1000 }],
    { priceField: "price", fallbackField: "sourcePrice" },
    { direction: "decrease", mode: "percentage", amount: 30 },
  );
  assert.equal(rows[0].price, 700);
});
