const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {initializeTestEnvironment, assertSucceeds, assertFails} = require('@firebase/rules-unit-testing');
const {doc, getDoc, runTransaction, collection, getDocs, query, where} = require('firebase/firestore');
(async () => {
  const env = await initializeTestEnvironment({projectId: 'demo-get-estimates', firestore: {
    rules: fs.readFileSync(path.resolve(__dirname, '../../../firestore.rules'), 'utf8'),
  }});
  try {
    const db = env.authenticatedContext('retry-owner').firestore();
    const ref = doc(db, 'product_drafts', 'retry-stable-id');
    await assertSucceeds(getDoc(ref));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'product_drafts', 'missing-id')));
    const commit = () => runTransaction(db, async tx => {
      const prior = await tx.get(ref);
      if (!prior.exists()) tx.set(ref, {
        uid: 'retry-owner', role: 'architect', ownerRole: 'architect',
        type: 'architect_design', status: 'pending', description: 'A courtyard gate',
        assetUrls: ['https://example.test/photo.jpg'],
      });
    });
    await assertSucceeds(commit());
    // Replay after a lost acknowledgement must preserve the existing draft.
    await assertSucceeds(commit());
    const result = await getDocs(query(collection(db, 'product_drafts'),
      where('uid', '==', 'retry-owner'), where('role', '==', 'architect'),
      where('ownerRole', '==', 'architect'), where('type', '==', 'architect_design')));
    assert.equal(result.size, 1);
    await assertFails(getDoc(doc(env.authenticatedContext('other').firestore(), 'product_drafts', 'retry-stable-id')));
    console.log('PASS stable design retry, missing-ID preflight, and existing-draft privacy');
  } finally { await env.cleanup(); }
})().catch(error => {console.error(error); process.exitCode = 1;});
