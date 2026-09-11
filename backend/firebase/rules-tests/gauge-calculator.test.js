const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, getDoc, getDocs, collection, updateDoc, deleteDoc, serverTimestamp } = require('firebase/firestore');
(async () => {
  const env = await initializeTestEnvironment({ projectId: 'demo-get-estimates', firestore: { rules: fs.readFileSync(path.resolve(__dirname, '../../../firestore.rules'), 'utf8') } });
  try {
    await env.withSecurityRulesDisabled(async (ctx) => {
      for (const role of ['admin', 'support', 'cto', 'homeowner', 'fabricator', 'mag']) await setDoc(doc(ctx.firestore(), 'users', `gauge-${role}`), { role });
    });
    const admin = env.authenticatedContext('gauge-admin').firestore();
    const master = doc(admin, 'gauge_calculator_config/master');
    const config = { schemaVersion: 1, revision: 1, updatedBy: 'gauge-admin', createdAt: serverTimestamp(), updatedAt: serverTimestamp(), categories: [], products: [], gauges: [], materials: [], rateOverrides: [] };
    await assertSucceeds(setDoc(master, config));
    await assertSucceeds(getDoc(master));
    await assertSucceeds(updateDoc(master, { revision: 2, updatedAt: serverTimestamp() }));
    await assertFails(updateDoc(master, { gauges: 'invalid' }));
    await assertFails(updateDoc(master, { updatedBy: 'other' }));
    await assertFails(deleteDoc(master));
    const saved = doc(admin, 'gauge_calculations', 'test');
    const calculation = { schemaVersion: 1, currency: 'PKR', createdBy: 'gauge-admin', createdAt: serverTimestamp(), input: {}, result: { finalPrice: 10900, totalArea: 24 } };
    await assertSucceeds(setDoc(saved, calculation));
    await assertSucceeds(getDocs(collection(admin, 'gauge_calculations')));
    await assertFails(updateDoc(saved, { 'result.finalPrice': 99 }));
    await assertFails(deleteDoc(saved));
    await assertFails(setDoc(doc(admin, 'gauge_calculations', 'negative'), { ...calculation, result: { finalPrice: -1, totalArea: 24 } }));
    const running = { ...calculation, input: { calculationBasis: 'running_ft', length: 10, lengthUnit: 'ft', quantity: 1 }, result: { calculationBasis: 'running_ft', totalLength: 10, finalPrice: 3375 } };
    await assertSucceeds(setDoc(doc(admin, 'gauge_calculations', 'running'), running));
    await assertFails(setDoc(doc(admin, 'gauge_calculations', 'zero-length'), { ...running, result: { ...running.result, totalLength: 0 } }));
    await assertFails(setDoc(doc(admin, 'gauge_calculations', 'mixed-basis'), { ...running, input: {} }));
    for (const role of ['support', 'cto']) {
      const db = env.authenticatedContext(`gauge-${role}`).firestore();
      await assertSucceeds(getDoc(doc(db, 'gauge_calculator_config/master')));
      await assertSucceeds(getDoc(doc(db, 'gauge_calculations/test')));
    }
    for (const db of ['homeowner', 'fabricator', 'mag'].map((role) => env.authenticatedContext(`gauge-${role}`).firestore()).concat(env.unauthenticatedContext().firestore())) {
      await assertFails(getDoc(doc(db, 'gauge_calculator_config/master')));
      await assertFails(setDoc(doc(db, 'gauge_calculator_config/master'), config));
      await assertFails(getDocs(collection(db, 'gauge_calculations')));
      await assertFails(setDoc(doc(db, 'gauge_calculations/forged'), calculation));
    }
    console.log('PASS gauge calculator: staff access, private masters/history, immutable snapshots and invalid write rejection');
  } finally { await env.cleanup(); }
})().catch((error) => { console.error(error); process.exitCode = 1; });
