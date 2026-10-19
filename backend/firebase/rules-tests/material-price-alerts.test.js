const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { collection, doc, getDocs, setDoc, updateDoc, deleteDoc } = require('firebase/firestore');
(async () => {
 const env = await initializeTestEnvironment({projectId: 'demo-get-estimates', firestore: {rules:fs.readFileSync(path.resolve(__dirname,'../../../firestore.rules'),'utf8')}});
 try {
  await env.withSecurityRulesDisabled(async c => {
   const db=c.firestore();
   for(const role of ['admin','homeowner','fabricator','support']) await setDoc(doc(db,'users',role),{role});
   await setDoc(doc(db,'admin_price_notifications','price-1'),{type:'material_price_changed',changes:[{material:'Steel',oldPrice:100,newPrice:120}]});
  });
  for(const uid of ['admin','s2agUHKHhqgYRK8RVCRP60Axqvk2']) await assertSucceeds(getDocs(collection(env.authenticatedContext(uid).firestore(),'admin_price_notifications')));
  for(const uid of ['homeowner','fabricator','support']) await assertFails(getDocs(collection(env.authenticatedContext(uid).firestore(),'admin_price_notifications')));
  await assertFails(getDocs(collection(env.unauthenticatedContext().firestore(),'admin_price_notifications')));
  const adminDb=env.authenticatedContext('admin').firestore();
  await assertFails(setDoc(doc(adminDb,'admin_price_notifications','fake'),{changes:[]}));
  await assertFails(updateDoc(doc(adminDb,'admin_price_notifications','price-1'),{changes:[]}));
  await assertFails(deleteDoc(doc(adminDb,'admin_price_notifications','price-1')));
  console.log('PASS: admin/owner read, other roles and guests denied, all client writes denied');
 } finally {await env.cleanup();}
})().catch(e=>{console.error(e);process.exitCode=1});
