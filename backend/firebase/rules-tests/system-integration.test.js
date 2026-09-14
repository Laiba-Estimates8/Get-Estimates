"use strict";
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, setDoc, updateDoc, deleteDoc, getDoc, serverTimestamp, runTransaction} = require('firebase/firestore');
const {ref, uploadBytes, deleteObject, getBytes} = require('firebase/storage');
if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Emulator required');
const admin = require('../functions/node_modules/firebase-admin');
admin.initializeApp({projectId: 'demo-get-estimates'});
const {withdrawCatalogListingForReviewer} = require('../functions/lib/catalog_withdrawal');
const {cleanupExpiredPublishedMediaHolds} = require('../functions/lib/published_media_retention');
const db = admin.firestore();

async function main() {
  const root = path.resolve(__dirname, '../../..');
  const env = await initializeTestEnvironment({projectId: 'demo-get-estimates',
    firestore: {rules: fs.readFileSync(path.join(root, 'firestore.rules'), 'utf8')},
    storage: {rules: fs.readFileSync(path.join(root, 'storage.rules'), 'utf8')},
  });
  try {
    // User administration never inherits authority from a company email or UID.
    await db.doc('users/policy-target').set({role: 'hr', name: 'Keep me'});
    const allowed = ['CTO', 'admin', 'superadmin', 'super_admin', 'Super Admin', 'super-admin'];
    for (const [index, role] of allowed.entries()) {
      const uid = `policy-manager-${index}`;
      await db.doc(`users/${uid}`).set(index % 2 ? {role: 'hr', roles: [role]} : {role});
      const client = env.authenticatedContext(uid).firestore();
      await assertSucceeds(getDoc(doc(client, 'users/policy-target')));
      await assertSucceeds(updateDoc(doc(client, 'users/policy-target'), {role: 'fse', roles: ['fse']}));
      const created = doc(client, `users/policy-created-${index}`);
      await assertSucceeds(setDoc(created, {role: 'hr'}));
      await assertSucceeds(deleteDoc(created));
    }
    const denied = ['hr', 'operationsmanager', 'support', 'mag', 'magmanager', 'salesmanager',
      'fse', 'qc', 'vettingofficer', 'cx', 'financeaccounts', 'finance', 'finace',
      'technologydevelopment', 'architect', 'fabricator', 'homeowner', ''];
    for (const [index, role] of denied.entries()) {
      const uid = `policy-denied-${index}`;
      await db.doc(`users/${uid}`).set({role, roles: [role]});
      const client = env.authenticatedContext(uid, {email: 'staff@getestimates.pk', email_verified: true}).firestore();
      await assertFails(updateDoc(doc(client, 'users/policy-target'), {role: 'admin'}));
      await assertFails(updateDoc(doc(client, `users/${uid}`), {roles: ['admin']}));
      await assertFails(setDoc(doc(client, `users/policy-forbidden-${index}`), {role: 'admin'}));
      await assertFails(deleteDoc(doc(client, 'users/policy-target')));
      await assertSucceeds(updateDoc(doc(client, `users/${uid}`), {
        name: 'Own profile', fullName: 'Own profile', phone: '+923000000000',
        cnic: 'test-only', address: 'test-only', bankName: 'test-only',
        accountNumber: 'test-only', dateOfBirth: '2000-01-01', dob: '2000-01-01', birthday: '2000-01-01',
      }));
      await assertFails(updateDoc(doc(client, `users/${uid}`), {baseSalary: 999999}));
      await assertFails(updateDoc(doc(client, `users/${uid}`), {isActive: true, employeeId: 'changed'}));
    }
    for (const [uid, profile, token] of [
      ['policy-legacy-email', {role: 'hr'}, {email: 'davidfromkba@gmail.com', email_verified: true}],
      ['s2agUHKHhqgYRK8RVCRP60Axqvk2', {role: 'hr'}, {}],
      ['policy-inactive', {role: 'admin', isActive: false}, {}],
      ['policy-suspended', {role: 'CTO', accountStatus: 'suspended'}, {}],
    ]) {
      await db.doc(`users/${uid}`).set(profile);
      await assertFails(updateDoc(doc(env.authenticatedContext(uid, token).firestore(), 'users/policy-target'), {role: 'admin'}));
    }
    assert.equal((await db.doc('users/policy-target').get()).data().name, 'Keep me');
    console.log('PASS Office user/role management allows only active CTO/Admin/Super Admin; no email or UID bypass; self-profile retained');

    await db.doc('users/system-reviewer').set({role: 'mag'});
    await db.doc('users/system-owner').set({role: 'homeowner', purchasedAssetStrings: ['paid-record']});
    await db.doc('products/system-product').set({status: 'active', title: 'Paid design', images: [{url: 'original'}]});
    for (const id of ['system-mirror-a', 'system-mirror-b']) {
      await db.doc(`inspiration_gallery/${id}`).set({status: 'active', productId: 'system-product', imageUrl: 'original'});
      await db.doc(`inspiration_feed/gallery_${id}`).set({status: 'active'});
    }
    await db.doc('inspiration_feed/product_system-product').set({status: 'active'});
    await db.doc('homeowner_purchase_orders/system-order').set({status: 'approved', ownerUid: 'system-owner', productId: 'system-product'});
    await assert.rejects(withdrawCatalogListingForReviewer('system-owner', 'products', 'system-product'));
    await Promise.all([
      withdrawCatalogListingForReviewer('system-reviewer', 'products', 'system-product'),
      withdrawCatalogListingForReviewer('system-reviewer', 'inspiration_gallery', 'system-mirror-a'),
    ]);
    assert.equal((await db.doc('products/system-product').get()).data().status, 'deleted');
    assert.equal((await db.doc('products/system-product').get()).data().images[0].url, 'original');
    for (const id of ['system-mirror-a', 'system-mirror-b']) {
      assert.equal((await db.doc(`inspiration_gallery/${id}`).get()).data().status, 'deleted');
      assert.equal((await db.doc(`inspiration_feed/gallery_${id}`).get()).exists, false);
    }
    assert.equal((await db.doc('inspiration_feed/product_system-product').get()).exists, false);
    assert.equal((await db.doc('homeowner_purchase_orders/system-order').get()).data().status, 'approved');
    assert.deepEqual((await db.doc('users/system-owner').get()).data().purchasedAssetStrings, ['paid-record']);
    assert.ok((await db.doc('catalog_state/current').get()).data().updatedAt);

    const reviewer = env.authenticatedContext('system-reviewer');
    await assertFails(updateDoc(doc(reviewer.firestore(), 'products/system-product'), {status: 'active'}));
    await assertFails(deleteDoc(doc(reviewer.firestore(), 'products/system-product')));
    await assertSucceeds(getDoc(doc(env.unauthenticatedContext().firestore(), 'products/system-product')));
    const media = ref(reviewer.storage(), 'products/system-retained.jpg');
    await assertSucceeds(uploadBytes(media, new Uint8Array([1, 2, 3]), {contentType: 'image/jpeg'}));
    await assertFails(deleteObject(media));
    assert.equal((await getBytes(media)).byteLength, 3);
    console.log('PASS atomic catalog withdrawal, replay, mirror/feed removal, purchase/media retention and no client resurrection');

    const hold = db.doc('account_deletion_media_holds/system-designer');
    await hold.set({status: 'manual_review', expiresAt: admin.firestore.Timestamp.fromMillis(1)});
    await hold.collection('products').doc('keep').set({productPath: 'products/system-product'});
    await cleanupExpiredPublishedMediaHolds.run({scheduleTime: new Date().toISOString()});
    assert.equal((await hold.get()).data().status, 'manual_review');
    assert.equal((await hold.get()).data().expiresAt, undefined);
    assert.ok((await hold.get()).data().reviewRequestedAt);
    assert.equal((await hold.collection('products').doc('keep').get()).exists, true);
    assert.equal((await db.doc('products/system-product').get()).exists, true);
    console.log('PASS expired review holds retain purchased documents and inventories');

    for (const verified of [false, true]) {
      const legacy = env.authenticatedContext(`system-email-${verified}`, {email: 'davidfromkba@gmail.com', email_verified: verified});
      const write = setDoc(doc(legacy.firestore(), `products/system-email-${verified}`), {status: 'active'});
      await (verified ? assertSucceeds(write) : assertFails(write));
    }
    console.log('PASS legacy elevated email requires verified ownership');
    for (const email of ['staff@getestimates.pk', 'staff@crm.pk', 'hr@getestimates.pk']) {
      const unverified = env.authenticatedContext(`unverified-${email}`, {email, email_verified: false}).firestore();
      await assertFails(updateDoc(doc(unverified, 'users/system-owner'), {role: 'superadmin'}));
    }
    const reporter = env.authenticatedContext('unverified-reporter', {email: '123@getestimates.pk', email_verified: false});
    await assertFails(setDoc(doc(reporter.firestore(), 'social_content_planner_days/unverified'), {title: 'No access'}));
    const verifiedReporter = env.authenticatedContext('verified-reporter', {email: '123@getestimates.pk', email_verified: true});
    await assertSucceeds(setDoc(doc(verifiedReporter.firestore(), 'social_content_planner_days/verified'), {title: 'Allowed legacy reporter'}));
    console.log('PASS unverified company and reporter emails cannot gain elevated write access');

    await db.doc('users/system-fabricator').set({role: 'fabricator', accountStatus: 'approved', verificationStatus: 'approved'});
    await db.doc('fabricator_subscriptions/system-fabricator').set({status: 'active', currentPeriodEndAt: admin.firestore.Timestamp.fromMillis(Date.now() + 86400000)});
    await db.doc('fabricator_public_threads/system-thread').set({homeownerId: 'system-owner', fabricatorId: 'system-fabricator', participants: ['system-owner', 'system-fabricator']});
    const fab = env.authenticatedContext('system-fabricator').firestore();
    const estimateRef = doc(fab, 'saved_estimates/system-fabricator_fabricator_retry');
    const noticeRef = doc(fab, 'notifications/system-estimate-saved');
    const save = () => runTransaction(fab, async (transaction) => {
      const existing = await transaction.get(estimateRef);
      if (existing.exists()) return;
      transaction.set(estimateRef, {userId: 'system-fabricator', total: 14175, windowEstimates: [{width: '10.5', height: '9'}]});
      transaction.set(noticeRef, {userId: 'system-fabricator', targetUserId: 'system-fabricator', type: 'estimate_saved', read: false});
    });
    await assertSucceeds(save());
    await assertSucceeds(updateDoc(noticeRef, {read: true}));
    await assertSucceeds(save());
    assert.equal((await getDoc(noticeRef)).data().read, true);
    assert.equal((await getDoc(estimateRef)).data().total, 14175);
    console.log('PASS retry-safe Fabricator estimate save retains payload and notification read state');
    const message = {senderId: 'system-fabricator', senderRole: 'fabricator', threadId: 'system-thread', text: 'Reply', messageType: 'text', createdAt: serverTimestamp()};
    await assertFails(setDoc(doc(fab, 'fabricator_public_threads/system-thread/messages/no-kyc'), message));
    await db.doc('fabricators_verification/system-fabricator').set({status: 'approved'});
    await assertSucceeds(setDoc(doc(fab, 'fabricator_public_threads/system-thread/messages/approved'), message));
    await db.doc('fabricators_verification/system-fabricator').update({status: 'rejected'});
    await assertFails(setDoc(doc(fab, 'fabricator_public_threads/system-thread/messages/rejected'), message));
    await assertSucceeds(getDoc(doc(fab, 'fabricator_public_threads/system-thread/messages/approved')));
    console.log('PASS Fabricator reply requires canonical KYC while preserving historical access');
  } finally {
    await env.cleanup();
    await admin.app().delete();
  }
}
main().catch((error) => {console.error(error); process.exitCode = 1;});
