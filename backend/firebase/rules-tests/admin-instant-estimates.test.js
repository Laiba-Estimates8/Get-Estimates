const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, collection, updateDoc, deleteDoc } = require('firebase/firestore');
(async () => {
  const env = await initializeTestEnvironment({ projectId: 'demo-get-estimates', firestore: { rules: fs.readFileSync(path.resolve(__dirname, '../../../firestore.rules'), 'utf8') } });
  try {
    await env.withSecurityRulesDisabled(async (ctx) => { await setDoc(doc(ctx.firestore(), 'users/admin-estimate-owner'), { role: 'admin' }); });
    const admin = env.authenticatedContext('admin-estimate-owner').firestore();
    const homeowner = env.authenticatedContext('estimate-homeowner').firestore();
    const guest = env.unauthenticatedContext().firestore();
    const payload = { schemaVersion: 1, createdBy: 'admin-estimate-owner', createdAt: 123, items: [{ totalPkr: 200 }], totalPkr: 200, customer: { id: 'estimate-homeowner', name: 'Customer' } };
    const ref = doc(admin, 'admin_instant_estimates/example');
    await assertSucceeds(setDoc(ref, payload));
    await assertSucceeds(getDoc(ref));
    await assertSucceeds(getDocs(collection(admin, 'admin_instant_estimates')));
    await assertSucceeds(updateDoc(ref, { totalPkr: 300 }));
    await assertFails(updateDoc(ref, { createdBy: 'other' }));
    await assertFails(updateDoc(ref, { createdAt: 999 }));
    await assertFails(updateDoc(ref, { items: [] }));
    await assertFails(getDoc(doc(homeowner, 'admin_instant_estimates/example')));
    await assertFails(setDoc(doc(homeowner, 'admin_instant_estimates/forged'), { ...payload, createdBy: 'estimate-homeowner' }));
    await assertFails(getDocs(collection(guest, 'admin_instant_estimates')));
    await assertSucceeds(deleteDoc(ref));
    console.log('PASS admin estimate save, history, updates, immutable audit fields and customer privacy');
  } finally { await env.cleanup(); }
})().catch((error) => { console.error(error); process.exitCode = 1; });
