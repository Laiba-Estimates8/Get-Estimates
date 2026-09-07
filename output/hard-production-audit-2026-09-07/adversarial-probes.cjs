const path = require('node:path');
const fs = require('node:fs');
const assert = require('node:assert/strict');
const {createRequire} = require('node:module');
const root = path.resolve(__dirname, '../..');
const req = createRequire(path.join(root, 'backend/firebase/functions/package.json'));
if (!process.env.FIRESTORE_EMULATOR_HOST || !process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
  throw new Error('Local Firestore and Storage emulators are required');
}
const admin = req('firebase-admin');
admin.initializeApp({projectId: 'demo-get-estimates', storageBucket: 'demo-get-estimates.appspot.com'});
// Auth is deliberately stubbed; never contact the live identity service.
admin.auth().deleteUser = async () => {};
const db = admin.firestore();
const support = require(path.join(root, 'backend/firebase/functions/lib/fabricator_support'));
const deletion = require(path.join(root, 'backend/firebase/functions/lib/account_deletion'));
const results = [];
function record(name, pass, evidence) { results.push({name, pass, evidence}); }

(async () => {
  let denied = false;
  try { await support.getFabricatorSupportThread.run({}, {}); }
  catch (e) { denied = e.code === 'unauthenticated'; }
  record('Support rejects unauthenticated caller', denied, {denied});

  const uid = 'hard-audit-support-owner';
  await db.collection('users').doc(uid).set({role:'fabricator', roles:['fabricator','architect'], selectedRole:'architect'});
  const thread = db.collection('support_threads').doc(`fabricator_support_${uid}`);
  await thread.set({fabricatorId:uid, participants:[uid], status:'closed', lastMessage:'message-204'});
  const batch = db.batch();
  for (let i=0; i<205; i++) batch.set(thread.collection('messages').doc(`msg-${String(i).padStart(3,'0')}`), {
    text:`message-${i}`, senderId:uid, createdAt:admin.firestore.Timestamp.fromMillis(1000+i),
  });
  await batch.commit();
  const fetched = await support.getFabricatorSupportThread.run({}, {auth:{uid}});
  record('Support fetch includes newest persisted message', fetched.messages.some(m=>m.text==='message-204'), {
    stored:205, returned:fetched.messages.length, first:fetched.messages[0]?.text, last:fetched.messages.at(-1)?.text,
  });
  const status = (await thread.get()).data().status;
  record('Reading support preserves closed status', status === 'closed', {before:'closed', after:status});
  record('Selected Designer role routes to Designer support', fetched.threadId.startsWith('architect_support_'), {
    selectedRole:'architect', actualThread:fetched.threadId,
  });
  const sent = await support.sendFabricatorSupportMessage.run({text:'new-after-limit'}, {auth:{uid}});
  assert.equal((await thread.collection('messages').doc(sent.messageId).get()).exists, true);
  const reloaded = await support.getFabricatorSupportThread.run({}, {auth:{uid}});
  record('Newly sent support message appears after reload', reloaded.messages.some(m=>m.id===sent.messageId), {
    persisted:true, returned:reloaded.messages.length, present:reloaded.messages.some(m=>m.id===sent.messageId),
  });

  const deleteUid = 'hard-audit-delete-provider';
  await db.collection('users').doc(deleteUid).set({role:'architect', roles:['architect','fabricator'],
    accountStatus:'pending_deletion', accountDeletionScheduledFor:admin.firestore.Timestamp.fromMillis(0)});
  const privateThreads = [];
  for (const role of ['architect','fabricator']) {
    const ref = db.collection('support_threads').doc(`${role}_support_${deleteUid}`);
    await ref.set({[`${role}Id`]:deleteUid, participants:[deleteUid], requesterRole:role});
    await ref.collection('messages').doc('private').set({senderId:deleteUid, text:'Private audit fixture'});
    privateThreads.push(ref);
  }
  await deletion.cleanupScheduledAccountDeletions.run({scheduleTime:new Date().toISOString()});
  const accountRemoved = !(await db.collection('users').doc(deleteUid).get()).exists;
  assert.equal(accountRemoved, true, 'The deletion job must actually execute before evaluating orphan content');
  const retained = [];
  for (const ref of privateThreads) {
    if ((await ref.get()).exists) retained.push(ref.path);
    if ((await ref.collection('messages').doc('private').get()).exists) retained.push(`${ref.path}/messages/private`);
  }
  record('Deleted provider private support data is purged', retained.length===0, {accountRemoved, retained});

  fs.writeFileSync(path.join(__dirname,'results.json'), JSON.stringify({results},null,2));
  for (const r of results) console.log(`${r.pass?'PASS':'FAIL'} ${r.name}: ${JSON.stringify(r.evidence)}`);
  await admin.app().delete();
  process.exitCode = results.some(r=>!r.pass) ? 1 : 0;
})().catch(error=>{console.error(error);process.exitCode=2;});
