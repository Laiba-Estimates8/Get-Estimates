import test from "node:test";
import assert from "node:assert/strict";
import {canDeleteDesignerListing, designerListingOwner} from "../designer_listing_policy";

test("designer ownership supports published and historical fields without treating admin uploads as designs", () => {
  assert.equal(designerListingOwner({uid: "admin", role: "admin"}), "");
  assert.equal(designerListingOwner({uid: "owner", type: "architect_design"}), "owner");
  assert.equal(designerListingOwner({creatorUid: "owner", creatorRole: "designer"}), "owner");
});
test("only the owner can withdraw approved, rejected and pending designs; retries are allowed", () => {
  for (const status of ["approved", "rejected", "pending", "deleted"]) {
    const record = {uid: "owner", role: "architect", status};
    assert.equal(canDeleteDesignerListing(record, "owner"), true);
    assert.equal(canDeleteDesignerListing(record, "other"), false);
  }
  assert.equal(canDeleteDesignerListing({uid: "owner", role: "admin", status: "approved"}, "owner"), false);
  assert.equal(canDeleteDesignerListing({uid: "other", creatorUid: "owner", creatorRole: "designer", status: "approved"}, "owner"), false);
});
