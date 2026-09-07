const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, collection, query, where, updateDoc } = require('firebase/firestore');
(async () => {
  const env = await initializeTestEnvironment({ projectId: 'demo-get-estimates', firestore: { rules: fs.readFileSync(path.resolve(__dirname, '../../../firestore.rules'), 'utf8') } });
  try {
    await env.withSecurityRulesDisabled(async (ctx) => {
      for (const [uid, role] of [['notification-admin', 'admin'], ['notification-fabricator', 'fabricator'], ['notification-designer', 'architect']]) {
        await setDoc(doc(ctx.firestore(), `users/${uid}`), { role });
      }
    });
    const admin = env.authenticatedContext('notification-admin').firestore();
    for (const uid of ['notification-fabricator', 'notification-designer']) {
      const user = env.authenticatedContext(uid).firestore();
      const other = env.authenticatedContext('notification-unrelated').firestore();
      const notificationPath = `notifications/announcement_${uid}`;
      await assertSucceeds(setDoc(doc(admin, notificationPath), { targetUserId: uid, title: 'Updates', message: 'Your professional workspace', body: 'Your professional workspace', audience: 'professional', action: 'announcement', isRead: false }));
      await assertSucceeds(getDocs(query(collection(user, 'notifications'), where('targetUserId', '==', uid))));
      await assertSucceeds(updateDoc(doc(user, notificationPath), { isRead: true }));
      await assertSucceeds(updateDoc(doc(user, `users/${uid}`), { fcmTokens: ['device-token'], fcmTokenLastUpdatedAt: new Date() }));
      await assertFails(getDoc(doc(other, notificationPath)));
      await assertFails(updateDoc(doc(other, notificationPath), { isRead: true }));
      await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), notificationPath)));
    }
    console.log('PASS professional admin send, own inbox/read state, device registration and recipient isolation');
  } finally { await env.cleanup(); }
})().catch((error) => { console.error(error); process.exitCode = 1; });
