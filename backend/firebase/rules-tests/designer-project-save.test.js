const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {initializeTestEnvironment, assertSucceeds, assertFails} = require('@firebase/rules-unit-testing');
const {doc, setDoc, getDoc, runTransaction, serverTimestamp} = require('firebase/firestore');
(async () => {
  const env = await initializeTestEnvironment({projectId:'demo-get-estimates', firestore:{rules:fs.readFileSync(path.resolve(__dirname,'../../../firestore.rules'),'utf8')}});
  try {
    await env.withSecurityRulesDisabled(async context => {
      await setDoc(doc(context.firestore(),'users','project-owner'), {role:'fabricator',roles:['fabricator','architect'],selectedRole:'fabricator',name:'Project Owner'});
      await setDoc(doc(context.firestore(),'users','other-owner'), {role:'architect',roles:['architect'],name:'Other Owner'});
    });
    const db = env.authenticatedContext('project-owner').firestore();
    const ref = doc(db,'users','project-owner');
    async function save(status, operationId) {
      const receipt = doc(db,'users','project-owner','designerProjectUploadReceipts',operationId);
      await runTransaction(db, async tx => {
        const oldReceipt = await tx.get(receipt); if(oldReceipt.exists()) return;
        const old = await tx.get(ref); const ws = old.data().architectWorkspace || {};
        tx.update(ref, {architectWorkspace:{...ws,revision:(ws.revision||0)+1,projects:[{id:'project-1',title:'Courtyard',description:'Project description',client:'Lahore',assetUrls:['https://example.test/image.jpg'],status,uploadOperationId:operationId}]},updatedAt:serverTimestamp()});
        tx.set(receipt,{operationId,projectId:'project-1',ownerUid:'project-owner',committedAt:serverTimestamp()});
      });
    }
    await assertSucceeds(save('Pending','initial'));
    assert.equal((await getDoc(ref)).data().architectWorkspace.projects[0].status,'Pending');
    await assertSucceeds(save('Active','edit'));
    const saved=(await getDoc(ref)).data();
    assert.equal(saved.architectWorkspace.projects[0].status,'Active');
    assert.equal(saved.architectWorkspace.revision,2);
    assert.deepEqual(saved.roles,['fabricator','architect']);
    await assertSucceeds(save('Pending','initial'));
    assert.equal((await getDoc(ref)).data().architectWorkspace.projects[0].status,'Active');
    const outsider=env.authenticatedContext('other-owner').firestore();
    await assertFails(setDoc(doc(outsider,'users','project-owner'),{architectWorkspace:{revision:3,projects:[]}},{merge:true}));
    console.log('PASS initial workspace creation, Pending save, Active edit, immutable replay and owner isolation');
  } finally { await env.cleanup(); }
})().catch(e=>{console.error(e);process.exitCode=1;});
