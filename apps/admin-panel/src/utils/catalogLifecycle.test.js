import assert from "node:assert/strict";
import test from "node:test";
import { isCatalogWithdrawn, successfulWithdrawalIds } from "./catalogLifecycle.js";

test("withdrawn products stay out of Admin lists and catalog synchronization", () => {
  assert.equal(isCatalogWithdrawn({status: " Deleted "}), true);
  assert.equal(isCatalogWithdrawn({status: "active", deletedAt: {seconds: 1}}), true);
  for (const status of [undefined, "active", "published", "archived"]) {
    assert.equal(isCatalogWithdrawn({status}), false);
  }
});

test("partial bulk withdrawal keeps failed records visible", () => {
  assert.deepEqual(successfulWithdrawalIds([
    {status: "fulfilled", value: "removed"},
    {status: "rejected", reason: new Error("permission denied")},
    {status: "fulfilled", value: undefined},
    {status: "fulfilled", value: ""},
  ]), ["removed"]);
  assert.deepEqual(successfulWithdrawalIds([]), []);
});
