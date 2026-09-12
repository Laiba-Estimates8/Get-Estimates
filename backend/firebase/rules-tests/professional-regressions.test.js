"use strict";

const fs = require("node:fs");
const path = require("node:path");
const {initializeTestEnvironment, assertFails, assertSucceeds} = require("@firebase/rules-unit-testing");
const {doc, setDoc, updateDoc, deleteDoc, getDoc, collection, getDocs, query, where, limit, serverTimestamp, arrayUnion} = require("firebase/firestore");
const {ref, uploadBytes, deleteObject} = require("firebase/storage");

async function main() {
  const root = path.resolve(__dirname, "../../..");
  const env = await initializeTestEnvironment({
    projectId: "demo-get-estimates",
    firestore: {rules: fs.readFileSync(path.join(root, "firestore.rules"), "utf8")},
    storage: {rules: fs.readFileSync(path.join(root, "storage.rules"), "utf8")},
  });
  const designer = env.authenticatedContext("qa-designer");
  const homeowner = env.authenticatedContext("qa-homeowner");
  const outsider = env.authenticatedContext("qa-outsider");
  const db = designer.firestore();
  const draft = {
    uid: "qa-designer", role: "architect", ownerRole: "architect",
    type: "architect_design", description: "Initial description", status: "pending",
  };
  const submission = {
    uid: "qa-designer", architectId: "qa-designer", role: "architect",
    fullName: "QA Designer", registrationNumber: "registration-1",
    credentialStoragePath: "architects/credentials/qa-designer/revision-1.pdf",
    status: "pending", verificationStatus: "pending",
    accountStatus: "verification_pending", submissionRevision: 1,
  };
  try {
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "users", "qa-designer"), {
        role: "architect", roles: ["architect"], accountStatus: "approved",
      });
      await setDoc(doc(ctx.firestore(), "users", "qa-homeowner"), {role: "homeowner"});
      await setDoc(doc(ctx.firestore(), "product_drafts", "qa-draft"), draft);
      await setDoc(doc(ctx.firestore(), "architect_verification", "qa-designer"), {
        ...submission, status: "approved", verificationStatus: "approved", reviewedByUid: "reviewer",
      });
      await setDoc(doc(ctx.firestore(), "fabricator_public_threads", "qa-thread"), {
        homeownerId: "qa-homeowner", fabricatorId: "qa-designer",
        participants: ["qa-homeowner", "qa-designer"],
      });
      await setDoc(doc(ctx.firestore(), "architect_inquiries", "qa-inquiry"), {
        homeownerUid: "qa-homeowner", architectUid: "qa-designer", status: "new",
      });
      await setDoc(doc(ctx.firestore(), "architect_inquiries", "qa-inquiry", "messages", "private"), {text: "private history"});
    });
    await assertFails(updateDoc(doc(homeowner.firestore(), "fabricator_public_threads", "qa-thread"), {
      fabricatorId: "qa-outsider", participants: ["qa-homeowner", "qa-outsider"],
    }));
    await assertFails(deleteDoc(doc(homeowner.firestore(), "architect_inquiries", "qa-inquiry")));
    await assertFails(getDoc(doc(outsider.firestore(), "architect_inquiries", "qa-inquiry", "messages", "private")));
    console.log("PASS conversation identities and histories stay private");

    for (const parent of ['architect_inquiries/qa-inquiry', 'fabricator_public_threads/qa-thread']) {
      const message = {senderId: 'qa-homeowner', senderRole: 'homeowner', threadId: 'qa-thread', text: 'Shared product', createdAt: serverTimestamp()};
      const product = {id: 'sku', designId: 'gallery', title: 'Design', description: 'Details', imageUrl: 'https://example.com/image.jpg'};
      await assertSucceeds(setDoc(doc(homeowner.firestore(), `${parent}/messages/product-valid`), {...message, messageType: 'product', product}));
      await assertSucceeds(setDoc(doc(homeowner.firestore(), `${parent}/messages/photo-valid`), {...message, messageType: 'image', imageBase64: 'a'.repeat(100)}));
      await assertFails(setDoc(doc(homeowner.firestore(), `${parent}/messages/photo-oversized`), {...message, messageType: 'image', imageBase64: 'a'.repeat(800001)}));
      await assertFails(setDoc(doc(homeowner.firestore(), `${parent}/messages/product-invalid`), {...message, messageType: 'product', product: {...product, imageUrl: 'file:///private/image.jpg'}}));
      await assertFails(setDoc(doc(homeowner.firestore(), `${parent}/messages/product-missing`), {...message, messageType: 'product'}));
      await assertFails(setDoc(doc(homeowner.firestore(), `${parent}/messages/product-extra`), {...message, messageType: 'product', product: {...product, privateToken: 'forged'}}));
      await assertFails(setDoc(doc(outsider.firestore(), `${parent}/messages/outsider`), {...message, senderId: 'qa-outsider', messageType: 'product', product}));
    }
    console.log('PASS professional chat photo/product schema and participant checks');

    await assertFails(setDoc(doc(db, "product_drafts", "qa-forged"), {...draft, status: "approved"}));
    await assertFails(setDoc(doc(db, "product_drafts", "qa-forged-review"), {...draft, approvedByUid: "qa-designer"}));
    await assertFails(updateDoc(doc(db, "product_drafts", "qa-draft"), {status: "approved"}));
    await assertSucceeds(updateDoc(doc(db, "product_drafts", "qa-draft"), {
      description: "Edited", descriptionText: "Edited", descriptionHtml: "",
    }));
    await assertSucceeds(getDocs(query(collection(db, "product_drafts"),
      where("uid", "==", "qa-designer"), where("role", "==", "architect"),
      where("ownerRole", "==", "architect"), where("type", "==", "architect_design"))));
    await assertFails(updateDoc(doc(outsider.firestore(), "product_drafts", "qa-draft"), {description: "Stolen"}));
    console.log("PASS draft editing, ownership and moderation isolation");

    await assertFails(updateDoc(doc(db, "architect_verification", "qa-designer"), {registrationNumber: "replacement"}));
    await assertFails(updateDoc(doc(db, "architect_verification", "qa-designer"), {reviewedByUid: "qa-designer"}));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), "architect_verification", "qa-designer"), {
        ...submission, status: "rejected", verificationStatus: "rejected", reviewedByUid: "reviewer",
      });
    });
    await assertSucceeds(setDoc(doc(db, "architect_verification", "qa-designer"), {
      ...submission, submissionRevision: 2,
      credentialStoragePath: "architects/credentials/qa-designer/revision-2.pdf",
    }));
    await assertFails(setDoc(doc(db, "architect_verification", "qa-designer"), {...submission, submissionRevision: 2}));
    const evidence = ref(designer.storage(), submission.credentialStoragePath);
    await assertSucceeds(uploadBytes(evidence, new Uint8Array([1, 2, 3]), {contentType: "application/pdf"}));
    await assertFails(uploadBytes(evidence, new Uint8Array([4, 5, 6]), {contentType: "application/pdf"}));
    console.log("PASS immutable evidence and revisioned rejected-to-pending recovery");

    await assertSucceeds(setDoc(doc(db, "users", "qa-designer"), {
      architectWorkspace: {profileName: "QA Designer", profileLocation: "Lahore", profileRole: "Designer"},
    }, {merge: true}));
    await assertFails(setDoc(doc(db, "architect_public_profiles", "qa-designer"), {
      uid: "qa-designer", verificationStatus: "pending",
    }));
    console.log("PASS nested identity and server-owned public projection");
    await assertSucceeds(setDoc(doc(db, "users", "qa-designer"), {
      fullName: "Identity", name: "Identity", city: "Lahore",
      roles: arrayUnion("architect"), selectedRole: "architect", selectedRoleAt: serverTimestamp(),
      updatedAt: serverTimestamp(),
      architectWorkspace: {profileName: "Identity", profileLocation: "Lahore", profileRole: "Designer", updatedAt: serverTimestamp()},
    }, {merge: true}));
    await assertFails(setDoc(doc(db, "users", "qa-designer"), {
      selectedRole: "architect", roles: ["architect"], architectWorkspace: {verificationStatus: "approved"},
    }, {merge: true}));
    console.log("PASS atomic role/identity completion without approval injection");
    await assertSucceeds(updateDoc(doc(db, "users", "qa-designer"), {
      'architectWorkspace.projects': [{id: 'one', title: 'Accepted project'}],
      'architectWorkspace.revision': 1,
    }));
    await assertFails(updateDoc(doc(db, "users", "qa-designer"), {
      'architectWorkspace.projects': [{id: 'stale', title: 'Stale replacement'}],
      'architectWorkspace.revision': 1,
    }));
    console.log("PASS stale workspace project revision denied");

    await assertSucceeds(setDoc(doc(db, 'users', 'qa-designer'), {
      fullName: 'Designer Profile', name: 'Designer Profile',
      phoneNumber: '+923001112233', phone: '+923001112233',
      contactEmail: 'designer@example.com', about: 'Homes & interiors', city: 'Lahore',
      architectWorkspace: {profileName: 'Designer Profile', profileLocation: 'Lahore',
        profileBio: 'Homes & interiors', profileRole: 'Designer', profileSpecialties: 'Interior design'},
      updatedAt: serverTimestamp(),
    }, {merge: true}));
    const savedProfile = (await getDoc(doc(db, 'users', 'qa-designer'))).data();
    if (savedProfile.architectWorkspace.projects[0].id !== 'one' ||
        savedProfile.architectWorkspace.profileSpecialties !== 'Interior design' ||
        savedProfile.role !== 'architect') throw new Error('Profile save lost role, specialty or projects');
    await assertFails(setDoc(doc(outsider.firestore(), 'users', 'qa-designer'), {about: 'overwrite'}, {merge: true}));
    console.log('PASS full Designer edit payload persists without losing projects or role');

    await env.withSecurityRulesDisabled(async (ctx) => {
      const seed = ctx.firestore();
      await setDoc(doc(seed, 'users', 'qa-vendor'), {role: 'fabricator', verificationStatus: 'approved', city: ' Lahore ', workCategoryCode: 'FWC-1'});
      await setDoc(doc(seed, 'fabricators_verification', 'qa-vendor'), {status: 'approved'});
      await setDoc(doc(seed, 'bid_projects', 'qa-eligible-marketplace'), {
        homeownerId: 'qa-homeowner', homeownerCityNormalized: 'LAHORE',
        source: 'homeowner_app', workCategoryCode: 'FWC-1', scope: 'windows', status: 'Live',
        projectTitle: 'Eligible window request', createdAt: new Date(2026, 0, 1),
        expiresAt: new Date(Date.now() + 86400000), estimatePayload: {width: 4, height: 5, budgetPkr: 40000},
      });
      for (let i = 0; i < 81; i++) {
        await setDoc(doc(seed, 'bid_projects', `qa-other-category-${i}`), {
          homeownerId: 'qa-homeowner', homeownerCityNormalized: 'LAHORE',
          source: 'homeowner_app', workCategoryCode: 'FWC-2', scope: 'main_gate', status: 'Live',
          createdAt: new Date(2026, 0, 2, 0, i), expiresAt: new Date(Date.now() + 86400000),
        });
      }
    });
    const {listFabricatorOpenBidProjects} = require('../functions/lib/fabricator_bid_marketplace');
    const feed = await listFabricatorOpenBidProjects.run({}, {auth: {uid: 'qa-vendor'}, app: {appId: 'test'}});
    const eligible = feed.listings.find((item) => item.projectId === 'qa-eligible-marketplace');
    if (!eligible || eligible.estimatePayload.width !== 4 || eligible.estimatedAmountByApp !== 40000)
      throw new Error('Eligible marketplace project hidden behind first page or payload altered');
    if (feed.listings.some((item) => item.projectId.startsWith('qa-other-category')))
      throw new Error('Unrelated work category leaked into marketplace');
    console.log('PASS marketplace paginates past 81 unrelated projects with intact estimate fields');


    await env.withSecurityRulesDisabled(async (ctx) => {
      for (let i = 0; i < 12; i++) {
        await setDoc(doc(ctx.firestore(), "architect_public_profiles", `qa-hidden-${i}`), {
          verificationStatus: "approved", profileComplete: true, accountStatus: "suspended",
        });
      }
      await setDoc(doc(ctx.firestore(), "architect_public_profiles", "qa-visible"), {
        verificationStatus: "approved", profileComplete: true, accountStatus: "approved",
      });
    });
    const guest = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(guest, "architect_public_profiles", "qa-hidden-0")));
    const visible = await getDocs(query(collection(guest, "architect_public_profiles"),
      where("verificationStatus", "==", "approved"), where("profileComplete", "==", true),
      where("accountStatus", "==", "approved"), limit(12)));
    if (!visible.docs.some((row) => row.id === "qa-visible")) throw new Error("Eligible profile hidden by excluded records");
    console.log("PASS restricted profiles denied and excluded before the directory limit");
    await assertFails(updateDoc(doc(homeowner.firestore(), "users", "qa-homeowner"), {
      purchasedAssetStrings: ['forged-entitlement'],
    }));
    console.log("PASS purchase entitlements are server-owned");
    const operationId = 'qa-proof-operation';
    const proof = ref(designer.storage(), `fabricators/subscriptions/payment_proofs/qa-designer/${operationId}/proof.jpg`);
    const metadata = {contentType: 'image/jpeg', customMetadata: {ownerUid: 'qa-designer', clientOperationId: operationId}};
    await assertSucceeds(uploadBytes(proof, new Uint8Array([1, 2, 3]), metadata));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'fabricator_subscription_payment_requests', `qa-designer_${operationId}`),
        {ownerUid: 'qa-designer', status: 'submitted'});
      await updateDoc(doc(ctx.firestore(), 'users', 'qa-designer'), {accountStatus: 'approved', verificationStatus: 'approved'});
      await setDoc(doc(ctx.firestore(), 'architect_verification', 'qa-designer'), {status: 'approved'});
    });
    await assertFails(uploadBytes(proof, new Uint8Array([4, 5, 6]), metadata));
    await assertFails(deleteObject(proof));
    await assertSucceeds(setDoc(doc(db, 'architect_inquiries', 'qa-inquiry', 'messages', 'allowed'),
      {senderId: 'qa-designer', senderRole: 'architect', text: 'Allowed reply'}));
    await env.withSecurityRulesDisabled(async (ctx) => {
      await updateDoc(doc(ctx.firestore(), 'users', 'qa-designer'), {accountStatus: 'suspended'});
    });
    await assertFails(setDoc(doc(db, 'architect_inquiries', 'qa-inquiry', 'messages', 'suspended'),
      {senderId: 'qa-designer', senderRole: 'architect', text: 'Blocked reply'}));
    console.log('PASS submitted proof cannot be replaced/deleted and suspended Designer replies are denied');
  } finally {
    await env.cleanup();
  }
}
main().catch((error) => { console.error(error); process.exitCode = 1; });
