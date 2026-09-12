import assert from "node:assert/strict";
import test from "node:test";
import {designerProfessionLabel, designerPublicIdentity, designerPublicStatus, fabricatorPublicEnabled, isProfessionalAccountRestricted} from "../professional_visibility";

test("designer profession uses the saved role without guessing from the auth role", () => {
  assert.equal(designerProfessionLabel("Architect"), "Architect");
  assert.equal(designerProfessionLabel(" interior_designer "), "Interior Designer");
  assert.equal(designerProfessionLabel("Interior Designer"), "Interior Designer");
  assert.equal(designerProfessionLabel(undefined), "Designer");
  assert.equal(designerProfessionLabel("Designer"), "Designer");
});

test("Office approval is authoritative and account restrictions override it", () => {
  assert.equal(designerPublicStatus({role: "architect", accountStatus: "approved"}, {status: "approved"}), "approved");
  assert.equal(designerPublicStatus({role: "architect", verificationStatus: "approved"}, {status: "rejected"}), "rejected");
  for (const accountStatus of ["suspended", "disabled", "deleted", "pending_deletion", "verification_rejected"]) {
    assert.equal(isProfessionalAccountRestricted(accountStatus), true);
    assert.equal(designerPublicStatus({accountStatus}, {status: "approved"}), "restricted");
  }
  assert.equal(designerPublicStatus({role: "architect"}, {}), "pending");
});

test("Designer completion follows saved identity, never a stale flag or approval", () => {
  const complete = designerPublicIdentity({
    fullName: "Saved Designer", city: "Lahore", about: "Public bio",
    architectWorkspace: {profileName: "Old", profileComplete: false},
  });
  assert.equal(complete.profileName, "Saved Designer");
  assert.equal(complete.profileComplete, true);
  assert.equal(complete.profileBio, "Public bio");
  assert.equal(designerPublicStatus({role: "architect"}, {}), "pending");
  assert.equal(designerPublicIdentity({architectWorkspace: {profileComplete: true}}).profileComplete, false);
  assert.equal(designerPublicIdentity({fullName: "+923331234567", city: "Lahore"}).profileComplete, false);
  assert.equal(designerPublicIdentity({architectWorkspace: {profileName: "Legacy", profileLocation: "Karachi"}}).profileComplete, true);
});

test("canonical KYC and current role cannot be replaced by legacy approval", () => {
  for (const role of ['architect', 'designer']) {
    assert.equal(designerPublicStatus({role, verificationStatus: 'approved'}, {}), 'pending');
    assert.equal(designerPublicStatus({role}, {status: 'approved'}), 'approved');
  }
  assert.equal(designerPublicStatus({role: 'homeowner'}, {status: 'approved'}), 'restricted');
  assert.equal(fabricatorPublicEnabled({role: 'fabricator', verificationStatus: 'approved'}, {}), false);
  assert.equal(fabricatorPublicEnabled({role: 'homeowner'}, {status: 'approved'}), false);
  assert.equal(fabricatorPublicEnabled({roles: ['fabricator']}, {status: 'approved'}), true);
  assert.equal(fabricatorPublicEnabled({role: 'fabricator', accountStatus: 'suspended'}, {status: 'approved'}), false);
});
