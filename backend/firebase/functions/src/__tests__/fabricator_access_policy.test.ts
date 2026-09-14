import test from "node:test";
import assert from "node:assert/strict";
import {canAccessFabricatorMarketplace} from "../fabricator_access_policy";

test("marketplace requires a fabricator role and approved verification", () => {
  assert.equal(canAccessFabricatorMarketplace({role: "homeowner"}, {status: "approved"}), false);
  assert.equal(canAccessFabricatorMarketplace({role: "fabricator"}, {status: "rejected"}), false);
  assert.equal(canAccessFabricatorMarketplace({roles: ["fabricator"]}, {status: "approved"}), true);
  for (const accountStatus of ["suspended", "disabled", "pending_deletion", "deleted", "rejected"]) {
    assert.equal(canAccessFabricatorMarketplace({role: "fabricator", accountStatus}, {status: "approved"}), false);
  }
  assert.equal(canAccessFabricatorMarketplace({role: "fabricator", verificationStatus: "approved"}, {status: "pending"}), false);
  assert.equal(canAccessFabricatorMarketplace({role: "architect", roles: ["fabricator"], verificationStatus: "approved"}, {}), false);
});
