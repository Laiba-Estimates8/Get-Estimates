"use strict";

const fs = require("fs");
const path = require("path");
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
} = require("firebase/firestore");
const {
  ref,
  uploadBytes,
} = require("firebase/storage");

const ROOT = path.resolve(__dirname, "../../..");
const OWNER = "fabricator-owner";
const OTHER = "other-user";
const OFFICE = "office-reviewer";

async function main() {
  const testEnv = await initializeTestEnvironment({
    projectId: "demo-get-estimates",
    firestore: {rules: fs.readFileSync(path.join(ROOT, "firestore.rules"), "utf8")},
    storage: {rules: fs.readFileSync(path.join(ROOT, "storage.rules"), "utf8")},
  });

  try {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, "users", OWNER), {
        role: "fabricator",
        roles: ["fabricator"],
        verificationStatus: "approved",
      });
      await setDoc(doc(db, "users", OFFICE), {
        role: "financeaccounts",
        roles: ["financeaccounts"],
      });
      await setDoc(doc(db, "fabricators", OWNER), {
        uid: OWNER,
        businessName: "Safe Metal Works",
        city: "Lahore",
        publicProfileEnabled: true,
        source: "fabricator_app",
      });
      await setDoc(doc(db, "app_config", "fabricator_public_profile_rollout"), {
        publicReadsEnabled: false,
        migrationVersion: 1,
      });
      await setDoc(doc(db, "fabricators_verification", OWNER), {
        uid: OWNER,
        fabricatorId: OWNER,
        ntnNumber: "private-ntn",
        status: "pending",
      });
      await setDoc(doc(db, "fabricator_subscriptions", OWNER), {
        ownerUid: OWNER,
        status: "trialing",
      });
      await setDoc(doc(db, "fabricator_subscription_payment_requests", "request-1"), {
        ownerUid: OWNER,
        fabricatorId: OWNER,
        status: "submitted",
        revision: 1,
      });
    });

    const guestDb = testEnv.unauthenticatedContext().firestore();
    const ownerDb = testEnv.authenticatedContext(OWNER).firestore();
    const otherDb = testEnv.authenticatedContext(OTHER).firestore();
    const officeDb = testEnv.authenticatedContext(OFFICE).firestore();

    await assertFails(getDoc(doc(guestDb, "fabricators", OWNER)));
    await assertFails(updateDoc(
      doc(officeDb, "app_config", "fabricator_public_profile_rollout"),
      {publicReadsEnabled: true},
    ));
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await updateDoc(
        doc(context.firestore(), "app_config", "fabricator_public_profile_rollout"),
        {publicReadsEnabled: true},
      );
    });
    await assertSucceeds(getDoc(doc(guestDb, "fabricators", OWNER)));
    await assertFails(getDoc(doc(guestDb, "fabricators_verification", OWNER)));
    await assertSucceeds(getDoc(doc(ownerDb, "fabricators_verification", OWNER)));
    await assertFails(getDoc(doc(otherDb, "fabricators_verification", OWNER)));

    await assertFails(setDoc(doc(ownerDb, "fabricators", "unsafe-profile"), {
      uid: OWNER,
      phoneNumber: "+923001234567",
      publicProfileEnabled: true,
      source: "fabricator_app",
    }));
    await assertFails(setDoc(doc(ownerDb, "fabricator_subscriptions", "owner-created"), {
      ownerUid: OWNER,
      status: "active",
      entitlementActive: true,
    }));
    await assertFails(setDoc(doc(ownerDb, "fabricator_subscription_payment_requests", "owner-created"), {
      ownerUid: OWNER,
      status: "submitted",
    }));
    await assertFails(updateDoc(doc(officeDb, "fabricator_subscription_payment_requests", "request-1"), {
      status: "approved",
    }));

    const ownerStorage = testEnv.authenticatedContext(OWNER).storage();
    const otherStorage = testEnv.authenticatedContext(OTHER).storage();
    const validBytes = new Uint8Array(1024);
    const oversizedBytes = new Uint8Array((5 * 1024 * 1024) + 1);
    await assertSucceeds(uploadBytes(
      ref(ownerStorage, `fabricators/licenses/${OWNER}/registration.pdf`),
      validBytes,
      {contentType: "application/pdf"},
    ));
    await assertFails(uploadBytes(
      ref(ownerStorage, `fabricators/licenses/${OWNER}/oversized.pdf`),
      oversizedBytes,
      {contentType: "application/pdf"},
    ));
    await assertFails(uploadBytes(
      ref(ownerStorage, `fabricators/licenses/${OWNER}/script.exe`),
      validBytes,
      {contentType: "application/octet-stream"},
    ));
    await assertFails(uploadBytes(
      ref(otherStorage, `fabricators/licenses/${OWNER}/cross-user.pdf`),
      validBytes,
      {contentType: "application/pdf"},
    ));

    console.log("Fabricator Firestore and Storage security rules passed.");
  } finally {
    await testEnv.cleanup();
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
