import assert from "node:assert/strict";
import test from "node:test";
import {designerPublicStatus, isProfessionalAccountRestricted} from "../professional_visibility";

test("Office approval is authoritative and account restrictions override it", () => {
  assert.equal(designerPublicStatus({accountStatus: "approved"}, {status: "approved"}), "approved");
  assert.equal(designerPublicStatus({verificationStatus: "approved"}, {status: "rejected"}), "rejected");
  for (const accountStatus of ["suspended", "disabled", "deleted", "pending_deletion", "verification_rejected"]) {
    assert.equal(isProfessionalAccountRestricted(accountStatus), true);
    assert.equal(designerPublicStatus({accountStatus}, {status: "approved"}), "restricted");
  }
  assert.equal(designerPublicStatus({}, {}), "pending");
});
