const fs = require('node:fs');
const path = require('node:path');
const {initializeTestEnvironment, assertSucceeds, assertFails} = require('@firebase/rules-unit-testing');
const {doc, setDoc, updateDoc} = require('firebase/firestore');
(async () => {
 const env = await initializeTestEnvironment({projectId:'demo-get-estimates',firestore:{rules:fs.readFileSync(path.resolve(__dirname,'../../../firestore.rules'),'utf8')}});
 try {
  await env.withSecurityRulesDisabled(async c => {
   for (const status of ['pending','approved']) await setDoc(doc(c.firestore(),'product_drafts',status), {
    uid:'owner',createdBy:'owner',role:'architect',ownerRole:'architect',type:'architect_design',status,
    title:'Original',description:'Original',assetUrls:['https://example.test/a.jpg']});
  });
  const owner = env.authenticatedContext('owner').firestore();
  const ref = doc(owner,'product_drafts','pending');
  await assertSucceeds(updateDoc(ref,{title:'Updated',description:'Full story',categoryId:'main_gate',
    category:'Main Gates',assetUrls:['https://example.test/b.jpg'],categoryTags:['Modern'],tags:['Lahore'],
    imageUrl:'https://example.test/b.jpg',imageUrls:['https://example.test/b.jpg'],
    galleryImageUrls:['https://example.test/b.jpg'],thumbnailUrl:'https://example.test/b.jpg',storagePath:'architect_designs/owner/b.jpg'}));
  await assertFails(updateDoc(ref,{status:'approved'}));
  await assertFails(updateDoc(ref,{uid:'other'}));
  await assertFails(updateDoc(ref,{publishedProductId:'bypass'}));
  await assertFails(updateDoc(doc(owner,'product_drafts','approved'),{title:'Changed'}));
  await assertFails(updateDoc(doc(env.authenticatedContext('other').firestore(),'product_drafts','pending'),{title:'Changed'}));
  console.log('PASS full edit, ownership, approval and publication boundaries');
 } finally {await env.cleanup();}
})().catch(e=>{console.error(e);process.exitCode=1;});
