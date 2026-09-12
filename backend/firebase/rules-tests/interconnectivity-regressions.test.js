const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, setDoc, getDoc, updateDoc, serverTimestamp} = require('firebase/firestore');
const admin = require('../functions/node_modules/firebase-admin');
admin.initializeApp({projectId: 'demo-get-estimates'});
const {submitFabricatorBid, sendFabricatorBidChatMessage, sendHomeownerBidChatMessage} = require('../functions/lib/fabricator_bid_submission');
const {applyVerifiedPurchase, storeAccountToken, validatePurchaseInitiator,
  reconcileVerifiedStoreNotification, retryPendingStoreNotifications} = require('../functions/lib/fabricator_store_billing');

async function main() {
  const env = await initializeTestEnvironment({projectId: 'demo-get-estimates',
    firestore: {rules: fs.readFileSync(path.resolve(__dirname, '../../../firestore.rules'), 'utf8')}});
  const db = admin.firestore();
  try {
    const uid = 'audit-vendor';
    await db.doc('users/audit-homeowner').set({role: 'homeowner', accountStatus: 'active'});
    const purchase = {transactionId: 'transaction-1', originalTransactionId: 'chain-1',
      accountToken: storeAccountToken(uid), active: true, observedAt: 100,
      cancelAtPeriodEnd: false, productId: 'getestimates_fabricator_silver_monthly',
      expiresAt: new Date(Date.now() + 86400000), storeEnvironment: 'sandbox'};
    validatePurchaseInitiator(uid, undefined);
    validatePurchaseInitiator(uid, uid);
    for (const value of ['other-account', '', null, 1]) {
      assert.throws(() => validatePurchaseInitiator(uid, value), {code: 'permission-denied'});
    }
    // A missing legacy hint never allows an unbound receipt to acquire an owner.
    await assert.rejects(applyVerifiedPurchase(uid, 'ios', {...purchase, accountToken: ''}), {code: 'permission-denied'});
    const delayed = {...purchase, transactionId: 'delayed-tx', originalTransactionId: 'delayed-chain',
      accountToken: storeAccountToken('delayed-owner')};
    assert.equal(await reconcileVerifiedStoreNotification('ios', delayed), false);
    assert.equal(await reconcileVerifiedStoreNotification('ios', delayed), false);
    let recovery = await db.collection('store_notification_recovery').get();
    assert.equal(recovery.size, 1);
    await assertFails(getDoc(doc(env.authenticatedContext(uid).firestore(), recovery.docs[0].ref.path)));
    await assertFails(setDoc(doc(env.authenticatedContext(uid).firestore(), 'store_notification_recovery/forged'), {status: 'pending'}));
    await db.doc(`store_account_bindings/${delayed.accountToken}`).set({uid: 'delayed-owner'});
    await retryPendingStoreNotifications();
    assert.equal((await recovery.docs[0].ref.get()).data().status, 'resolved');
    assert.equal((await db.doc('fabricator_subscriptions/delayed-owner').get()).data().status, 'active');
    await retryPendingStoreNotifications();
    assert.equal((await db.collection('fabricator_subscriptions/delayed-owner/events').get()).size, 1);
    const unknown = {...delayed, transactionId: 'unknown', originalTransactionId: 'unknown', accountToken: ''};
    await reconcileVerifiedStoreNotification('ios', unknown);
    recovery = await db.collection('store_notification_recovery').where('status', '==', 'pending').get();
    await recovery.docs[0].ref.update({attempts: 23});
    await retryPendingStoreNotifications();
    assert.equal((await recovery.docs[0].ref.get()).data().status, 'manual_review');
    console.log('PASS legacy purchase ownership and private retry-safe store notification recovery');
    await assert.rejects(applyVerifiedPurchase('other-account', 'ios', purchase), {code: 'permission-denied'});
    await applyVerifiedPurchase(uid, 'ios', purchase);
    await assert.rejects(applyVerifiedPurchase('other-account', 'ios', {...purchase, transactionId: 'renewal-2'}), {code: 'already-exists'});
    await applyVerifiedPurchase(uid, 'ios', {...purchase, active: false, observedAt: 200});
    await applyVerifiedPurchase(uid, 'ios', purchase);
    assert.equal((await db.doc(`fabricator_subscriptions/${uid}`).get()).data().status, 'expired');
    await applyVerifiedPurchase(uid, 'ios', {...purchase, transactionId: 'renewal-2', observedAt: 300});
    assert.equal((await db.doc(`fabricator_subscriptions/${uid}`).get()).data().status, 'active');
    const android = {...purchase, transactionId: 'play-token', originalTransactionId: 'play-token', observedAt: 400};
    await applyVerifiedPurchase(uid, 'android', android);
    await assert.rejects(applyVerifiedPurchase('other-account', 'android', {...android,
      transactionId: 'play-upgrade-token', originalTransactionId: 'play-upgrade-token',
      linkedTransactionId: 'play-token', accountToken: storeAccountToken('other-account'), observedAt: 500}), {code: 'already-exists'});
    const payer = 'replacement-payer';
    const yearly = {...android, accountToken: storeAccountToken(payer), transactionId: 'yearly-token', originalTransactionId: 'yearly-token',
      productId: 'getestimates_fabricator_silver_yearly', expiresAt: new Date(Date.now() + 300 * 86400000)};
    await applyVerifiedPurchase(payer, 'android', yearly);
    const monthly = {...yearly, transactionId: 'monthly-token', originalTransactionId: 'monthly-token', linkedTransactionId: 'yearly-token',
      productId: 'getestimates_fabricator_gold_monthly', expiresAt: new Date(Date.now() + 30 * 86400000), observedAt: 600};
    await applyVerifiedPurchase(payer, 'android', monthly);
    assert.equal((await db.doc(`fabricator_subscriptions/${payer}`).get()).data().planId, 'gold_monthly');
    await applyVerifiedPurchase(payer, 'android', {...yearly, observedAt: 700});
    assert.equal((await db.doc(`fabricator_subscriptions/${payer}`).get()).data().planId, 'gold_monthly');
    const user = {role: 'fabricator', city: 'Lahore', workCategoryCode: 'FWC-1', verificationStatus: 'approved'};
    await db.doc(`users/${uid}`).set(user);
    const audit = require('node:child_process').spawnSync(process.execPath,
      [path.resolve(__dirname, '../functions/tools/audit-professional-kyc.js'), '--project', 'demo-get-estimates'],
      {encoding: 'utf8', env: process.env});
    assert.equal(audit.status, 0, audit.stderr);
    assert.ok(audit.stdout.includes('legacyApprovedMissingCanonical'));
    assert.equal((await db.doc(`fabricators_verification/${uid}`).get()).exists, false);
    await db.doc(`fabricators_verification/${uid}`).set({status: 'approved'});
    const project = db.doc('bid_projects/audit-project');
    await project.set({status: 'live', homeownerId: 'audit-homeowner', homeownerCityNormalized: 'LAHORE', workCategoryCode: 'FWC-1'});
    const input = {projectId: project.id, quotationAmount: 1000, customerBudget: 1000,
      proposalText: 'Test proposal', clientOperationId: 'audit-operation-123'};
    const context = {auth: {uid, token: {}}, app: {appId: 'test'}, rawRequest: {}};
    await assert.rejects(submitFabricatorBid.run(input, {...context, app: undefined}), {code: 'failed-precondition'});
    for (const patch of [{role: 'homeowner'}, {role: 'fabricator', accountStatus: 'suspended'}]) {
      await db.doc(`users/${uid}`).set({...user, ...patch});
      await assert.rejects(submitFabricatorBid.run(input, context), {code: 'permission-denied'});
    }
    await db.doc(`users/${uid}`).set(user);
    await submitFabricatorBid.run(input, context);
    const chat = project.collection('vendor_chats').doc(uid);
    assert.equal((await chat.get()).exists, true);
    const chatInput = {projectId: project.id, vendorId: uid, text: 'Retry-safe message', clientOperationId: 'stable-message-operation'};
    await Promise.all([sendFabricatorBidChatMessage.run(chatInput, context), sendFabricatorBidChatMessage.run(chatInput, context)]);
    assert.equal((await chat.collection('messages').get()).size, 1);
    await assert.rejects(sendFabricatorBidChatMessage.run({...chatInput, text: 'Changed content'}, context), {code: 'already-exists'});
    await db.doc(`users/${uid}`).update({accountStatus: 'suspended'});
    await assert.rejects(sendFabricatorBidChatMessage.run({...chatInput, clientOperationId: 'suspended-message-operation'}, context), {code: 'permission-denied'});
    await db.doc(`users/${uid}`).set(user);
    const homeContext = {...context, auth: {uid: 'audit-homeowner', token: {}}};
    const homeInput = {...chatInput, text: 'Homeowner reply', clientOperationId: 'homeowner-message-operation'};
    await sendHomeownerBidChatMessage.run(homeInput, homeContext);
    await sendHomeownerBidChatMessage.run(homeInput, homeContext);
    assert.equal((await chat.collection('messages').get()).size, 2);
    await chat.delete();
    await project.update({status: 'closed'});
    assert.equal((await submitFabricatorBid.run(input, context)).idempotentReplay, true);
    assert.equal((await chat.get()).exists, true);
    await chat.update({lastMessage: 'New message'});
    await submitFabricatorBid.run(input, context);
    assert.equal((await chat.get()).data().lastMessage, 'New message');
    await project.collection('responses').doc(uid).delete();
    await assert.rejects(submitFabricatorBid.run(input, context), {code: 'failed-precondition'});

    await db.doc('users/audit-designer').set({role: 'architect', accountStatus: 'approved', verificationStatus: 'approved'});
    await db.doc('architect_verification/audit-designer').set({status: 'approved'});
    await db.doc('architect_inquiries/audit-inquiry').set({homeownerUid: 'audit-homeowner', architectUid: 'audit-designer', status: 'new'});
    for (const [senderId, senderRole] of [['audit-homeowner', 'homeowner'], ['audit-designer', 'architect']]) {
      await assertSucceeds(setDoc(doc(env.authenticatedContext(senderId).firestore(), `architect_inquiries/audit-inquiry/messages/unblocked-${senderRole}`), {
        senderId, senderRole, text: 'Allowed message', createdAt: serverTimestamp(), messageType: 'text',
      }));
    }
    for (const blocker of ['audit-homeowner_audit-designer', 'audit-designer_audit-homeowner']) {
      await db.doc(`user_blocks/${blocker}`).set({});
      for (const [senderId, senderRole] of [['audit-homeowner', 'homeowner'], ['audit-designer', 'architect']]) {
        const client = env.authenticatedContext(senderId).firestore();
        await assertFails(setDoc(doc(client, `architect_inquiries/audit-inquiry/messages/${senderRole}`), {
          senderId, senderRole, text: 'Blocked message', createdAt: serverTimestamp(), messageType: 'text',
        }));
        await assertSucceeds(getDoc(doc(client, 'architect_inquiries/audit-inquiry')));
      }
      await db.doc(`user_blocks/${blocker}`).delete();
    }
    const designer = env.authenticatedContext('audit-designer').firestore();
    const summary = {status: 'responded', architectMessage: 'Attempt', lastMessageSenderId: 'audit-designer', lastMessageSenderRole: 'architect', homeownerUnread: true, architectUnread: false};
    for (const [userPatch, verification] of [
      [{role: 'fabricator', accountStatus: 'approved'}, 'approved'],
      [{role: 'architect', accountStatus: 'approved'}, 'rejected'],
      [{role: 'architect', accountStatus: 'suspended'}, 'approved'],
    ]) {
      await db.doc('users/audit-designer').update(userPatch);
      await db.doc('architect_verification/audit-designer').set({status: verification});
      await assertFails(setDoc(doc(designer, 'architect_inquiries/audit-inquiry/messages/forbidden'), {senderId: 'audit-designer', senderRole: 'architect', text: 'Denied'}));
      await assertFails(updateDoc(doc(designer, 'architect_inquiries/audit-inquiry'), summary));
      await assertSucceeds(getDoc(doc(designer, 'architect_inquiries/audit-inquiry')));
    }
    console.log('Interconnectivity authorization, atomic bid retry, and bidirectional block regressions passed.');
  } finally {
    await env.clearFirestore();
    await env.cleanup();
    await admin.app().delete();
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
