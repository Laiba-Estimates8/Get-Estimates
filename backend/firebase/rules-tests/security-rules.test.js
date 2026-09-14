"use strict";

const fs = require("fs");
const path = require("path");
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require("@firebase/rules-unit-testing");
const {
  collection,
  collectionGroup,
  doc,
  getDocs,
  getDoc,
  setDoc,
  updateDoc,
  writeBatch,
  Timestamp,
  serverTimestamp,
} = require("firebase/firestore");
const {
  ref,
  getBytes,
  uploadBytes,
} = require("firebase/storage");

const ROOT = path.resolve(__dirname, "../../..");
const OWNER = "fabricator-owner";
const NEW_FABRICATOR = "new-fabricator";
const OTHER = "other-user";
const OFFICE = "office-reviewer";
const HOMEOWNER = "homeowner-owner";
const MAG = "mag-catalog-user";
const ADMIN = "admin-user";
const SOCIAL_REPORTER = "social-reporter-user";
const ARCHITECT = "architect-owner";
const CTO = "cto-user";
const SUPERADMIN = "superadmin-user";
const NEW_DESIGNER = "new-designer";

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
        accountStatus: "approved",
      });
      await setDoc(doc(db, "users", NEW_FABRICATOR), {
        role: "fabricator",
        roles: ["fabricator"],
        verificationStatus: "not_submitted",
      });
      await setDoc(doc(db, "users", OFFICE), {
        role: "financeaccounts",
        roles: ["financeaccounts"],
      });
      await setDoc(doc(db, "users", HOMEOWNER), {
        role: "homeowner",
        roles: ["homeowner"],
      });
      await setDoc(doc(db, "users", "dual-homeowner"), {
        role: "architect", roles: ["architect", "homeOwner"],
      });
      await setDoc(doc(db, "users", MAG), {
        role: "mag",
        roles: ["mag"],
        adminPanelRole: "mag",
      });
      await setDoc(doc(db, "users", ADMIN), {
        role: "admin",
        roles: ["admin"],
        adminPanel: true,
      });
      await setDoc(doc(db, "users", SOCIAL_REPORTER), {
        role: "social_reporter",
        roles: ["social_reporter"],
      });
      await setDoc(doc(db, "users", ARCHITECT), {
        role: "architect",
        roles: ["architect"],
        verificationStatus: "approved", accountStatus: "approved",
      });
      await setDoc(doc(db, "architect_verification", ARCHITECT), {status: "approved"});
      await setDoc(doc(db, "users", CTO), {
        role: "cto",
        roles: ["cto"],
      });
      await setDoc(doc(db, "users", SUPERADMIN), {
        role: "superadmin",
        roles: ["superadmin"],
      });
      await setDoc(doc(db, "architect_subscriptions", ARCHITECT), {
        architectId: ARCHITECT,
        ownerUid: ARCHITECT,
        accountRole: "architect",
        providerRole: "architect",
        status: "trialing",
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
      await setDoc(doc(db, "app_config", "home_owner_categories"), {
        version: 11,
      });
      await setDoc(doc(db, "app_config", "material_pricing"), {
        version: 2,
      });
      await setDoc(doc(db, "inspiration_gallery", "public-design"), {
        title: "Public design",
        status: "active",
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
      await setDoc(doc(db, "homeowner_purchase_orders", "homeowner-order"), {
        ownerUid: HOMEOWNER,
        status: "submitted",
        revision: 1,
      });
    });

    const guestDb = testEnv.unauthenticatedContext().firestore();
    const ownerDb = testEnv.authenticatedContext(OWNER).firestore();
    const newFabricatorDb = testEnv.authenticatedContext(NEW_FABRICATOR).firestore();
    const otherDb = testEnv.authenticatedContext(OTHER).firestore();
    const officeDb = testEnv.authenticatedContext(OFFICE).firestore();
    const homeownerDb = testEnv.authenticatedContext(HOMEOWNER).firestore();
    const magDb = testEnv.authenticatedContext(MAG).firestore();
    const adminDb = testEnv.authenticatedContext(ADMIN).firestore();
    const reporterDb = testEnv.authenticatedContext(SOCIAL_REPORTER).firestore();
    const architectDb = testEnv.authenticatedContext(ARCHITECT).firestore();
    const ctoDb = testEnv.authenticatedContext(CTO).firestore();
    const superadminDb = testEnv.authenticatedContext(SUPERADMIN).firestore();
    const newDesignerDb = testEnv.authenticatedContext(NEW_DESIGNER).firestore();
    const receipt = doc(architectDb, 'users', ARCHITECT, 'designerProjectUploadReceipts', 'qa-upload');
    const receiptValue = {operationId: 'qa-upload', projectId: 'qa-project', ownerUid: ARCHITECT,
      committedAt: serverTimestamp()};
    await assertSucceeds(setDoc(receipt, receiptValue));
    await assertSucceeds(getDoc(receipt));
    await assertFails(setDoc(receipt, receiptValue));
    await assertFails(getDoc(doc(otherDb, 'users', ARCHITECT, 'designerProjectUploadReceipts', 'qa-upload')));
    await assertFails(setDoc(doc(otherDb, 'users', ARCHITECT, 'designerProjectUploadReceipts', 'qa-forged'), {
      ...receiptValue, operationId: 'qa-forged'}));
    const deletionUid = 'qa-deletion-claim-guard';
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'users', deletionUid), {
        uid: deletionUid, role: 'architect', accountStatus: 'active',
      });
    });
    const deletionRef = doc(testEnv.authenticatedContext(deletionUid).firestore(), 'users', deletionUid);
    await assertSucceeds(updateDoc(deletionRef, {accountStatus: 'pending_deletion',
      accountDeletionRequestedAt: serverTimestamp(), accountDeletionScheduledFor: Timestamp.now()}));
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await updateDoc(doc(context.firestore(), 'users', deletionUid), {accountDeletionProcessingAt: serverTimestamp()});
    });
    await assertFails(updateDoc(deletionRef, {accountDeletionScheduledFor: Timestamp.fromMillis(Date.now() + 86400000)}));

    for (const client of [guestDb, architectDb, otherDb, adminDb, superadminDb]) {
      const hold = doc(client, 'account_deletion_media_holds', ARCHITECT);
      await assertFails(getDoc(hold));
      await assertFails(setDoc(hold, {status: 'released'}));
      await assertFails(getDoc(doc(client, 'account_deletion_media_holds', ARCHITECT, 'products', 'publication')));
    }

    // Anonymous clients may browse public catalog content but cannot touch
    // private identity or estimate data.
    await assertSucceeds(getDoc(doc(guestDb, "inspiration_gallery", "public-design")));
    await assertFails(getDoc(doc(guestDb, "users", HOMEOWNER)));
    await assertFails(setDoc(doc(guestDb, "saved_estimates", "guest-estimate"), {
      userId: HOMEOWNER,
    }));
    await assertFails(getDoc(doc(guestDb, "social_daily_platform_links", "2026-08-24")));
    await assertFails(setDoc(doc(guestDb, "social_content_planner_days", "2026-08-24"), {
      dateKey: "2026-08-24",
    }));
    await assertFails(setDoc(doc(guestDb, "contact_submissions", "invalid-lead"), {
      email: "not-an-email",
      source: "attacker",
      submittedAt: "now",
      secret: "unexpected",
    }));
    await assertFails(setDoc(doc(guestDb, "contact_submissions", "valid-lead"), {
      email: "visitor@example.com",
      source: "website_contact_form",
      submittedAt: new Date().toISOString(),
    }));
    await assertFails(setDoc(doc(guestDb, "newsletter_subscribers", "invalid-newsletter"), {
      email: "visitor@example.com",
      source: "attacker",
      submittedAt: new Date().toISOString(),
      status: "subscribed",
    }));

    // Office Suite Support Desk notes are private to support roles, while
    // direct-send operation records remain Firebase Admin SDK only.
    await assertSucceeds(setDoc(doc(adminDb, "support_threads", "office-support-test"), {
      subject: "Office support test",
      threadType: "cx_desk",
      participants: [ADMIN],
      status: "open",
      createdAt: new Date(),
      updatedAt: new Date(),
    }));
    await assertSucceeds(setDoc(doc(
      adminDb,
      "support_threads",
      "office-support-test",
      "internal_notes",
      "admin-note",
    ), {
      text: "Private support note",
      authorUid: ADMIN,
      createdAt: new Date(),
    }));
    await assertSucceeds(getDoc(doc(
      ctoDb,
      "support_threads",
      "office-support-test",
      "internal_notes",
      "admin-note",
    )));
    await assertFails(getDoc(doc(
      homeownerDb,
      "support_threads",
      "office-support-test",
      "internal_notes",
      "admin-note",
    )));
    await assertFails(setDoc(doc(
      adminDb,
      "support_message_operations",
      "client-write-blocked",
    ), {deliveryStatus: "accepted"}));
    await assertFails(setDoc(doc(
      adminDb,
      "support_provider_destinations",
      "office-support-test",
    ), {phoneE164: "923001234567"}));
    await assertFails(getDoc(doc(
      adminDb,
      "support_provider_destinations",
      "office-support-test",
    )));
    await assertFails(getDoc(doc(
      homeownerDb,
      "support_provider_destinations",
      "office-support-test",
    )));
    await assertSucceeds(setDoc(doc(
      adminDb,
      "support_message_templates",
      "support_follow_up",
    ), {
      name: "support_follow_up",
      displayName: "Support follow-up",
      languageCode: "en_US",
      status: "approved",
    }));
    await assertSucceeds(getDoc(doc(
      ctoDb,
      "support_message_templates",
      "support_follow_up",
    )));
    await assertFails(getDoc(doc(
      homeownerDb,
      "support_message_templates",
      "support_follow_up",
    )));

    // Homeowners can manage only their own account, estimates, and projects.
    await assertSucceeds(getDoc(doc(homeownerDb, "users", HOMEOWNER)));
    await assertFails(getDoc(doc(homeownerDb, "users", OWNER)));
    await assertSucceeds(updateDoc(doc(homeownerDb, "users", HOMEOWNER), {
      fullName: "Updated Homeowner",
    }));
    await assertFails(updateDoc(doc(homeownerDb, "users", HOMEOWNER), {
      role: "admin",
      roles: ["admin"],
      isAdmin: true,
    }));
    await assertSucceeds(updateDoc(doc(homeownerDb, "users", HOMEOWNER), {
      roles: ["homeowner", "architect"],
      selectedRole: "architect",
      selectedRoleAt: new Date(),
      updatedAt: new Date(),
    }));
    await assertFails(updateDoc(doc(homeownerDb, "users", HOMEOWNER), {
      roles: ["homeowner", "architect", "admin"],
      selectedRole: "architect",
      selectedRoleAt: new Date(),
      updatedAt: new Date(),
    }));
    await assertSucceeds(setDoc(doc(newDesignerDb, "users", NEW_DESIGNER), {
      uid: NEW_DESIGNER,
      phone: "+923001234567",
      phoneNumber: "+923001234567",
      role: "architect",
      roles: ["architect"],
      selectedRole: "architect",
      selectedRoleAt: new Date(),
      accountStatus: "verification_required",
      verificationStatus: "not_submitted",
      createdAt: serverTimestamp(),
      updatedAt: new Date(),
    }));
    await assertSucceeds(setDoc(doc(homeownerDb, "saved_estimates", "homeowner-estimate"), {
      userId: HOMEOWNER,
      title: "My estimate",
    }));
    await assertFails(setDoc(doc(homeownerDb, "saved_estimates", "cross-owner-estimate"), {
      userId: OTHER,
      title: "Not mine",
    }));
    await assertSucceeds(setDoc(doc(homeownerDb, "bid_projects", "homeowner-project"), {
      homeownerId: HOMEOWNER,
      title: "Main gate",
      projectTitle: "Main gate", scope: "main_gate", homeownerCity: "Lahore",
      estimatePayload: {}, status: "Live",
      expiresAt: Timestamp.fromMillis(Date.now() + 7 * 86400000),
    }));
    await assertSucceeds(setDoc(doc(testEnv.authenticatedContext("dual-homeowner").firestore(),
      "bid_projects", "dual-role-project"), {
      homeownerId: "dual-homeowner", projectTitle: "Main gate", scope: "main_gate",
      homeownerCity: "Lahore", estimatePayload: {}, status: "Live",
      expiresAt: Timestamp.fromMillis(Date.now() + 7 * 86400000),
    }));
    await assertFails(setDoc(doc(homeownerDb, "bid_projects", "invalid-project"), {
      homeownerId: OTHER, projectTitle: "Other owner's project",
    }));
    await assertFails(setDoc(doc(homeownerDb, "bid_projects", "malformed-owned-project"), {
      homeownerId: HOMEOWNER, projectTitle: "Incomplete",
    }));
    await assertFails(setDoc(doc(homeownerDb, "bid_projects", "expired-owned-project"), {
      homeownerId: HOMEOWNER, projectTitle: "Expired", scope: "main_gate",
      homeownerCity: "Lahore", estimatePayload: {}, status: "Live",
      expiresAt: Timestamp.fromMillis(Date.now() - 86400000),
    }));
    await assertSucceeds(updateDoc(doc(homeownerDb, "users", HOMEOWNER), {
      contactEmail: "owner@example.com", about: "Home owner",
    }));
    await assertFails(updateDoc(doc(homeownerDb, "users", HOMEOWNER), {
      email: "staff@getestimates.pk",
    }));
    const designerDb = testEnv.authenticatedContext(ARCHITECT).firestore();
    await assertSucceeds(updateDoc(doc(designerDb, "users", ARCHITECT), {
      architectWorkspace: {projects: [{title: "New project", status: "Planning"}],
        revision: 1, profileName: "Designer", profileComplete: true},
    }));
    await assertFails(updateDoc(doc(designerDb, "users", ARCHITECT), {
      architectWorkspace: {verificationStatus: "approved"},
    }));
    await assertSucceeds(getDoc(doc(designerDb, "architect_public_profiles", ARCHITECT)));
    await assertFails(setDoc(doc(designerDb, "architect_public_profiles", ARCHITECT), {
      uid: ARCHITECT, verificationStatus: "pending", profileComplete: true,
    }));
    await assertSucceeds(setDoc(doc(adminDb, "architect_public_profiles", ARCHITECT), {
      uid: ARCHITECT, verificationStatus: "pending", profileComplete: true,
    }));
    await assertFails(updateDoc(doc(designerDb, "architect_public_profiles", ARCHITECT), {
      verificationStatus: "approved",
    }));
    await assertFails(getDoc(doc(guestDb, "architect_public_profiles", ARCHITECT)));
    await assertSucceeds(updateDoc(doc(adminDb, "architect_public_profiles", ARCHITECT), {
      verificationStatus: "approved", accountStatus: "approved",
    }));
    await assertSucceeds(getDoc(doc(guestDb, "architect_public_profiles", ARCHITECT)));
    await assertFails(updateDoc(doc(designerDb, "architect_public_profiles", ARCHITECT), {
      accountStatus: "approved",
      verificationStatus: "pending",
    }));
    await assertSucceeds(updateDoc(doc(adminDb, "architect_public_profiles", ARCHITECT), {
      verificationStatus: "rejected", accountStatus: "suspended",
    }));
    await assertFails(updateDoc(doc(designerDb, "architect_public_profiles", ARCHITECT), {
      accountStatus: "approved",
    }));
    await assertFails(getDoc(doc(guestDb, "architect_public_profiles", ARCHITECT)));
    const contactId = 'public_contact_' + HOMEOWNER + '_' + OWNER;
    const contactRef = doc(homeownerDb, "fabricator_public_threads", contactId);
    await assertSucceeds(getDoc(contactRef));
    await assertSucceeds(getDocs(collection(contactRef, "messages")));
    const contactBatch = writeBatch(homeownerDb);
    contactBatch.set(contactRef, {homeownerId: HOMEOWNER, fabricatorId: OWNER,
      participants: [HOMEOWNER, OWNER]});
    contactBatch.set(doc(collection(contactRef, "messages")), {
      threadId: contactId, senderId: HOMEOWNER, senderRole: "homeowner", text: "Hello",
    });
    await assertSucceeds(contactBatch.commit());
    await assertSucceeds(getDocs(collection(contactRef, "messages")));
    await assertFails(getDocs(collection(testEnv.authenticatedContext(OTHER).firestore(),
      "fabricator_public_threads", contactId, "messages")));
    await assertFails(updateDoc(doc(homeownerDb, "bid_projects", "homeowner-project"), {
      estimatePayload: {budgetPkr: 1},
    }));

    await assertFails(setDoc(doc(reporterDb, "social_reporter_weekly", OTHER, "weeks", "2026-08-24"), {
      uid: OTHER,
      pdfUrl: "https://example.com/private.pdf",
    }));
    await assertSucceeds(setDoc(doc(reporterDb, "social_reporter_weekly", SOCIAL_REPORTER, "weeks", "2026-08-24"), {
      uid: SOCIAL_REPORTER,
      pdfUrl: "https://example.com/private.pdf",
    }));
    await assertFails(setDoc(doc(reporterDb, "social_daily_platform_links", "2026-08-24"), {
      dateKey: "2026-08-24",
      submittedByUid: OTHER,
    }));
    await assertSucceeds(setDoc(doc(reporterDb, "social_daily_platform_links", "2026-08-25"), {
      dateKey: "2026-08-25",
      submittedByUid: SOCIAL_REPORTER,
    }));
    await assertSucceeds(setDoc(doc(adminDb, "social_content_planner_days", "2026-08-24"), {
      dateKey: "2026-08-24",
      type: "event",
    }));
    await assertSucceeds(updateDoc(doc(homeownerDb, "bid_projects", "homeowner-project"), {
      status: "Closed",
      updatedAt: new Date(),
    }));
    await assertSucceeds(setDoc(doc(
      homeownerDb,
      "bid_projects",
      "homeowner-project",
      "vendor_chats",
      OWNER,
    ), {
      vendorId: OWNER,
    }));
    await assertFails(setDoc(doc(
      ownerDb,
      "bid_projects",
      "homeowner-project",
      "vendor_chats",
      OWNER,
    ), {
      vendorId: OWNER,
    }));
    await assertFails(getDocs(collectionGroup(ownerDb, "vendor_chats")));
    await assertFails(setDoc(doc(homeownerDb, "bids", "foreign-bid"), {
      customerId: OTHER,
      vendorId: "unrelated-vendor",
    }));
    await assertSucceeds(setDoc(doc(homeownerDb, "bids", "owned-bid"), {
      customerId: HOMEOWNER,
      vendorId: "assigned-vendor",
    }));
    await assertFails(updateDoc(doc(homeownerDb, "bids", "owned-bid"), {
      customerId: OTHER,
    }));
    await assertSucceeds(setDoc(doc(homeownerDb, "architect_inquiries", "homeowner-inquiry"), {
      homeownerUid: HOMEOWNER,
      architectUid: ARCHITECT,
      status: "new",
    }));
    await assertFails(updateDoc(doc(homeownerDb, "architect_inquiries", "homeowner-inquiry"), {
      architectUid: OTHER,
    }));
    await assertFails(updateDoc(doc(homeownerDb, "architect_inquiries", "homeowner-inquiry"), {
      architectMessage: "Spoofed architect response",
    }));
    await assertFails(setDoc(doc(
      homeownerDb,
      "architect_inquiries",
      "homeowner-inquiry",
      "messages",
      "spoofed-role",
    ), {
      senderId: HOMEOWNER,
      senderRole: "architect",
      text: "Spoofed architect message",
      createdAt: new Date(),
    }));
    await assertSucceeds(setDoc(doc(
      homeownerDb,
      "architect_inquiries",
      "homeowner-inquiry",
      "messages",
      "homeowner-message",
    ), {
      senderId: HOMEOWNER,
      senderRole: "homeowner",
      text: "Hello architect",
      createdAt: new Date(),
    }));
    await assertSucceeds(updateDoc(doc(homeownerDb, "architect_inquiries", "homeowner-inquiry"), {
      status: "awaiting_response",
      updatedAt: new Date(),
      homeownerMessage: "Hello architect",
      lastMessageAt: new Date(),
      lastMessageSenderId: HOMEOWNER,
      lastMessageSenderRole: "homeowner",
      homeownerUnread: false,
      architectUnread: true,
    }));
    await assertSucceeds(updateDoc(doc(architectDb, "architect_inquiries", "homeowner-inquiry"), {
      status: "responded",
      updatedAt: new Date(),
      architectMessage: "Hello homeowner",
      lastMessageAt: new Date(),
      lastMessageSenderId: ARCHITECT,
      lastMessageSenderRole: "architect",
      homeownerUnread: true,
      architectUnread: false,
    }));
    await assertSucceeds(getDocs(collection(homeownerDb, "architect_inquiries", "homeowner-inquiry", "messages")));
    await assertSucceeds(getDocs(collection(architectDb, "architect_inquiries", "homeowner-inquiry", "messages")));
    await assertFails(getDocs(collection(otherDb, "architect_inquiries", "homeowner-inquiry", "messages")));
    await assertSucceeds(updateDoc(doc(homeownerDb, "architect_inquiries", "homeowner-inquiry"), {
      homeownerUnread: false, homeownerLastReadAt: new Date(),
    }));
    await assertFails(setDoc(doc(homeownerDb, "inspiration_gallery", "homeowner-curation"), {
      title: "Not allowed",
    }));
    await assertSucceeds(getDoc(doc(homeownerDb, "homeowner_purchase_orders", "homeowner-order")));
    await assertFails(setDoc(doc(homeownerDb, "homeowner_purchase_orders", "client-created"), {
      ownerUid: HOMEOWNER,
      status: "approved",
    }));
    await assertFails(getDoc(doc(otherDb, "homeowner_purchase_orders", "homeowner-order")));
    await assertSucceeds(getDoc(doc(officeDb, "homeowner_purchase_orders", "homeowner-order")));

    // MA&G can curate every shared homeowner category surface, but cannot
    // change estimate pricing or private account data.
    await assertSucceeds(setDoc(doc(magDb, "inspiration_gallery", "mag-design"), {
      title: "MA&G design",
    }));
    await assertSucceeds(setDoc(doc(magDb, "products", "mag-product"), {
      title: "MA&G product",
    }));
    await assertSucceeds(setDoc(doc(magDb, "product_drafts", "mag-draft"), {
      title: "MA&G draft",
    }));
    await assertSucceeds(setDoc(doc(magDb, "categories", "main_gate"), {
      label: "Main Gates",
    }));
    await assertSucceeds(updateDoc(doc(magDb, "app_config", "home_owner_categories"), {
      version: 12,
    }));
    await assertFails(updateDoc(doc(magDb, "app_config", "material_pricing"), {
      version: 3,
    }));
    await assertFails(getDoc(doc(magDb, "saved_estimates", "homeowner-estimate")));

    // General office roles do not inherit catalog curation. Elevated admins do.
    await assertFails(setDoc(doc(officeDb, "products", "office-product"), {
      title: "Not allowed",
    }));
    await assertSucceeds(setDoc(doc(adminDb, "products", "admin-product"), {
      title: "Admin product",
    }));
    await assertSucceeds(updateDoc(doc(adminDb, "app_config", "material_pricing"), {
      version: 3,
    }));

    // Fabricators retain their own private verification access and cannot
    // curate the homeowner catalog.
    await assertFails(setDoc(doc(ownerDb, "categories", "fabricator-category"), {
      label: "Not allowed",
    }));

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
    await assertSucceeds(setDoc(doc(newFabricatorDb, "fabricators_verification", NEW_FABRICATOR), {
      uid: NEW_FABRICATOR,
      fabricatorId: NEW_FABRICATOR,
      companyName: "Aluminium Works",
      companyPersonName: "Ali Ahmed",
      ntnNumber: "123456",
      workCategoryCode: "FWC-1",
      contactPersonName: "Ali Ahmed",
      contactPersonMobileNumber: "+923000000001",
      businessLocation: "Lahore",
      licenseStoragePath: `fabricators/licenses/${NEW_FABRICATOR}/registration.png`,
      licenseFileName: "registration.png",
      registrationDocuments: [
        {
          storagePath: `fabricators/licenses/${NEW_FABRICATOR}/registration.png`,
          fileName: "registration.png",
          contentType: "image/png",
          byteLength: 845000,
          uploadedAt: "2026-07-31T08:00:00.000Z",
        },
      ],
      status: "pending",
      createdAt: new Date(),
      updatedAt: new Date(),
      source: "fabricator_app",
    }, {merge: true}));
    await assertFails(setDoc(doc(otherDb, "fabricators_verification", NEW_FABRICATOR), {
      uid: NEW_FABRICATOR,
      fabricatorId: NEW_FABRICATOR,
      companyName: "Cross User",
      status: "pending",
      source: "fabricator_app",
    }, {merge: true}));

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

    await assertSucceeds(getDoc(doc(architectDb, "architect_subscriptions", ARCHITECT)));
    await assertFails(getDoc(doc(otherDb, "architect_subscriptions", ARCHITECT)));
    await assertFails(getDocs(collection(architectDb, "architect_subscriptions")));
    await assertSucceeds(getDocs(collection(ctoDb, "architect_subscriptions")));
    await assertFails(setDoc(doc(architectDb, "architect_subscriptions", ARCHITECT), {
      architectId: ARCHITECT,
      ownerUid: ARCHITECT,
      accountRole: "architect",
      providerRole: "architect",
      status: "active",
    }, {merge: true}));
    await assertFails(setDoc(doc(officeDb, "architect_subscriptions", "office-created"), {
      architectId: "office-created",
      ownerUid: "office-created",
      accountRole: "architect",
      providerRole: "architect",
      status: "active",
    }));
    await assertSucceeds(setDoc(doc(ctoDb, "architect_subscriptions", "cto-created"), {
      architectId: "cto-created",
      ownerUid: "cto-created",
      accountRole: "architect",
      providerRole: "architect",
      status: "active",
    }));
    await assertSucceeds(updateDoc(doc(superadminDb, "architect_subscriptions", ARCHITECT), {
      status: "grace_period",
    }));
    await assertFails(updateDoc(doc(ctoDb, "architect_subscriptions", ARCHITECT), {
      ownerUid: OTHER,
    }));

    const ownerStorage = testEnv.authenticatedContext(OWNER).storage();
    const otherStorage = testEnv.authenticatedContext(OTHER).storage();
    const validReport = {
      reporterId: OWNER,
      reportedUserId: HOMEOWNER,
      targetType: "bid_chat",
      targetId: "bid-safety-test",
      reason: "Harassing messages",
      status: "open",
      createdAt: serverTimestamp(),
    };
    await assertSucceeds(
      setDoc(doc(ownerDb, "content_reports", "owner-report"), validReport),
    );
    await assertFails(
      setDoc(doc(otherDb, "content_reports", "forged-report"), validReport),
    );
    const blockRef = doc(ownerDb, "user_blocks", `${OWNER}_${HOMEOWNER}`);
    await assertSucceeds(setDoc(blockRef, {
      blockerId: OWNER,
      blockedId: HOMEOWNER,
      source: "bid_chat",
      createdAt: serverTimestamp(),
    }));
    await assertFails(updateDoc(blockRef, {blockedId: OTHER}));
    await assertFails(setDoc(
      doc(otherDb, "user_blocks", `${OWNER}_${HOMEOWNER}`),
      {blockerId: OWNER, blockedId: HOMEOWNER, source: "conversation", createdAt: serverTimestamp()},
    ));

    const validBytes = new Uint8Array(1024);
    const carouselPath = `carousel_thumbnails/v1/${'a'.repeat(64)}.webp`;
    const draftPath = 'product_drafts/private/original.webp';
    await testEnv.withSecurityRulesDisabled(async context => {
      await uploadBytes(ref(context.storage(), carouselPath), validBytes, {contentType: 'image/webp'});
      await uploadBytes(ref(context.storage(), draftPath), validBytes, {contentType: 'image/webp'});
    });
    const publicStorage = testEnv.unauthenticatedContext().storage();
    await assertSucceeds(getBytes(ref(publicStorage, carouselPath)));
    await assertFails(uploadBytes(ref(ownerStorage, carouselPath), validBytes));
    await assertFails(uploadBytes(ref(testEnv.authenticatedContext(ADMIN).storage(), carouselPath), validBytes));
    await assertFails(getBytes(ref(publicStorage, draftPath)));
    await assertFails(getBytes(ref(ownerStorage, draftPath)));
    const reviewerStorage = testEnv.authenticatedContext(ADMIN).storage();
    const reviewerDraftPath = 'catalog_draft_media/reviewer-draft/hero.webp';
    await testEnv.withSecurityRulesDisabled(async context => {
      await uploadBytes(ref(context.storage(), reviewerDraftPath), validBytes, {contentType: 'image/webp'});
    });
    await assertSucceeds(getBytes(ref(reviewerStorage, reviewerDraftPath)));
    await assertFails(getBytes(ref(publicStorage, reviewerDraftPath)));
    await assertFails(getBytes(ref(ownerStorage, reviewerDraftPath)));
    await assertFails(uploadBytes(ref(reviewerStorage, 'catalog_draft_media/reviewer-draft/token.webp'), validBytes, {
      contentType: 'image/webp', customMetadata: {firebaseStorageDownloadTokens: 'public-bearer-token'},
    }));
    await testEnv.withSecurityRulesDisabled(async context => {
      await setDoc(doc(context.firestore(), 'inspiration_gallery', 'draft_product_drafts_reviewer-draft'), {status: 'active'});
    });
    await assertSucceeds(getBytes(ref(publicStorage, reviewerDraftPath)));
    await testEnv.withSecurityRulesDisabled(async context => {
      await updateDoc(doc(context.firestore(), 'inspiration_gallery', 'draft_product_drafts_reviewer-draft'), {status: 'trash'});
    });
    await assertFails(getBytes(ref(publicStorage, reviewerDraftPath)));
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

    const architectCredentialPath =
      `architects/credentials/${OTHER}/registration.jpg`;
    await assertSucceeds(uploadBytes(
      ref(otherStorage, architectCredentialPath),
      validBytes,
      {contentType: "image/jpeg"},
    ));
    await assertFails(uploadBytes(
      ref(ownerStorage, architectCredentialPath),
      validBytes,
      {contentType: "image/jpeg"},
    ));
    await assertFails(uploadBytes(
      ref(otherStorage, `architects/credentials/${OTHER}/script.exe`),
      validBytes,
      {contentType: "application/octet-stream"},
    ));

    const homeownerStorage = testEnv.authenticatedContext(HOMEOWNER).storage();
    const homeownerPhoto = `homeowners/profile_photos/${HOMEOWNER}/profile.jpg`;
    await assertSucceeds(uploadBytes(
      ref(homeownerStorage, homeownerPhoto),
      validBytes,
      {contentType: "image/jpeg"},
    ));
    await assertSucceeds(getBytes(ref(homeownerStorage, homeownerPhoto)));
    await assertFails(getBytes(ref(otherStorage, homeownerPhoto)));

    const operationId = "hop_secureoperation123456";
    const proofPath = `homeowners/purchase_orders/payment_proofs/${HOMEOWNER}/${operationId}/proof.jpg`;
    await assertSucceeds(uploadBytes(
      ref(homeownerStorage, proofPath),
      validBytes,
      {
        contentType: "image/jpeg",
        customMetadata: {ownerUid: HOMEOWNER, clientOperationId: operationId},
      },
    ));
    await assertSucceeds(getBytes(ref(testEnv.authenticatedContext(ADMIN).storage(), proofPath)));
    await assertFails(getBytes(ref(otherStorage, proofPath)));
    await assertFails(uploadBytes(
      ref(homeownerStorage, `homeowners/purchase_orders/payment_proofs/${OTHER}/${operationId}/proof.jpg`),
      validBytes,
      {
        contentType: "image/jpeg",
        customMetadata: {ownerUid: OTHER, clientOperationId: operationId},
      },
    ));
    await assertFails(uploadBytes(
      ref(homeownerStorage, `homeowners/purchase_orders/payment_proofs/${HOMEOWNER}/${operationId}/forged.jpg`),
      validBytes,
      {
        contentType: "image/jpeg",
        customMetadata: {ownerUid: HOMEOWNER, clientOperationId: "wrong-operation"},
      },
    ));

    // Exercise the legacy secondary-role path, not the primary-role shortcut.
    for (const [id, roles, allowed] of [
      ["legacy-finance", ["homeowner", "FinanceAccounts"], true],
      ["legacy-hr", ["HR"], true],
      ["empty-roles", [], false],
      ["unknown-role", ["notfinanceaccounts"], false],
      ["role-delimiter", ["homeowner|financeaccounts"], false],
      ["malformed-roles", [null, 42], false],
    ]) {
      await testEnv.withSecurityRulesDisabled(async (context) => {
        await setDoc(doc(context.firestore(), "users", id), {
          role: "homeowner", roles,
        });
      });
      const read = getDocs(collection(testEnv.authenticatedContext(id).firestore(), "salary_logs"));
      await (allowed ? assertSucceeds(read) : assertFails(read));
    }

    console.log("Fabricator Firestore and Storage security rules passed.");
  } finally {
    await testEnv.cleanup();
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
