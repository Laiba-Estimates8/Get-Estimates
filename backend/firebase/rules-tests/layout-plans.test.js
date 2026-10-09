'use strict';
const fs = require('node:fs');
const path = require('node:path');
const {initializeTestEnvironment, assertSucceeds, assertFails} = require('@firebase/rules-unit-testing');
const {doc, setDoc, getDoc, getDocs, collection, query, where, updateDoc, writeBatch, serverTimestamp} = require('firebase/firestore');
const {ref, uploadBytes, getBytes} = require('firebase/storage');

async function main() {
  const root = path.resolve(__dirname, '../../..');
  const env = await initializeTestEnvironment({projectId: 'demo-get-estimates',
    firestore: {rules: fs.readFileSync(path.join(root, 'firestore.rules'), 'utf8')},
    storage: {rules: fs.readFileSync(path.join(root, 'storage.rules'), 'utf8')}});
  try {
    await env.clearFirestore();
    const ownerContext = env.authenticatedContext('layout-owner');
    const otherContext = env.authenticatedContext('layout-other');
    const staffContext = env.authenticatedContext('layout-admin');
    const owner = ownerContext.firestore(), other = otherContext.firestore(), admin = staffContext.firestore();
    const guest = env.unauthenticatedContext().firestore();
    await env.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'users/layout-admin'), {role: 'admin'});
      await setDoc(doc(ctx.firestore(), 'users/layout-owner'), {role: 'homeowner'});
      await setDoc(doc(ctx.firestore(), 'users/layout-other'), {role: 'homeowner'});
    });
    const request = () => ({ownerUid: 'layout-owner', brief: {
      city: 'Lahore', width: 30, depth: 60, unit: 'ft', roadSide: 'Not sure', floors: 2,
      bedrooms: 4, bathrooms: 3, kitchens: 1, parking: 1, household: 4, budget: '', notes: '', preferences: '',
    }, references: [], status: 'submitted', createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    latestVersionId: '', responseNote: '', respondedVersionId: ''});
    const id = 'layout-test'; const rootPath = `layout_plan_requests/${id}`;
    await assertSucceeds(getDoc(doc(owner, rootPath))); // Required for idempotent first submit.
    await assertFails(setDoc(doc(guest, rootPath), request()));
    await assertFails(setDoc(doc(other, rootPath), request()));
    await assertFails(setDoc(doc(owner, rootPath), {...request(), status: 'delivered'}));
    await assertFails(setDoc(doc(owner, rootPath), {...request(), brief: {...request().brief, width: -1}}));
    await assertFails(setDoc(doc(owner, rootPath), {...request(), references: ['layout_plans/another/private.jpg']}));
    await assertSucceeds(setDoc(doc(owner, rootPath), request()));
    await assertSucceeds(getDocs(query(collection(owner, 'layout_plan_requests'), where('ownerUid', '==', 'layout-owner'))));
    await assertFails(getDoc(doc(other, rootPath)));
    await assertFails(getDoc(doc(guest, rootPath)));
    await assertFails(getDocs(collection(owner, 'layout_plan_requests')));
    await assertFails(updateDoc(doc(owner, rootPath), {ownerUid: 'layout-other'}));
    await assertFails(updateDoc(doc(owner, rootPath), {status: 'completed'}));

    const pdfPath = `layout_plans/layout-owner/${id}/deliveries/v1.pdf`;
    const version = {title: 'Concept 1', notes: 'Reviewed concept', pdfPath, createdAt: serverTimestamp()};
    await assertFails(setDoc(doc(owner, `${rootPath}/versions/v1`), version));
    const delivery = writeBatch(admin);
    delivery.set(doc(admin, `${rootPath}/versions/v1`), version);
    delivery.update(doc(admin, rootPath), {status: 'delivered', latestVersionId: 'v1', updatedAt: serverTimestamp()});
    await assertSucceeds(delivery.commit());
    await assertSucceeds(getDoc(doc(owner, `${rootPath}/versions/v1`)));
    await assertFails(getDoc(doc(other, `${rootPath}/versions/v1`)));
    await assertFails(updateDoc(doc(admin, `${rootPath}/versions/v1`), {title: 'Overwrite'}));
    await assertFails(updateDoc(doc(owner, rootPath), {status: 'completed', respondedVersionId: 'v1', updatedAt: serverTimestamp()}));
    const response = writeBatch(owner);
    response.set(doc(owner, `${rootPath}/responses/v1`), {status: 'revision_requested', note: 'Larger kitchen', createdAt: serverTimestamp()});
    response.update(doc(owner, rootPath), {status: 'revision_requested', responseNote: 'Larger kitchen', respondedVersionId: 'v1', updatedAt: serverTimestamp()});
    await assertSucceeds(response.commit());
    await assertFails(updateDoc(doc(owner, `${rootPath}/responses/v1`), {note: 'Changed'}));
    // Reusing an old response must not authorize a new parent-state change.
    await assertSucceeds(updateDoc(doc(admin, rootPath), {status: 'delivered'}));
    await assertFails(updateDoc(doc(owner, rootPath), {status: 'completed', responseNote: '', respondedVersionId: 'v1', updatedAt: serverTimestamp()}));
    const revisedDelivery = writeBatch(admin);
    revisedDelivery.set(doc(admin, `${rootPath}/versions/v2`), {...version, title: 'Concept 2', pdfPath: pdfPath.replace('v1.pdf', 'v2.pdf')});
    revisedDelivery.update(doc(admin, rootPath), {status: 'delivered', latestVersionId: 'v2', updatedAt: serverTimestamp()});
    await assertSucceeds(revisedDelivery.commit());
    const acceptance = writeBatch(owner);
    acceptance.set(doc(owner, `${rootPath}/responses/v2`), {status: 'completed', note: '', createdAt: serverTimestamp()});
    acceptance.update(doc(owner, rootPath), {status: 'completed', responseNote: '', respondedVersionId: 'v2', updatedAt: serverTimestamp()});
    await assertSucceeds(acceptance.commit());

    const referencePath = `layout_plans/layout-owner/${id}/references/photo.jpg`;
    await assertSucceeds(uploadBytes(ref(ownerContext.storage(), referencePath), new Uint8Array([255,216,255]), {contentType:'image/jpeg'}));
    await assertFails(uploadBytes(ref(otherContext.storage(), referencePath), new Uint8Array([1]), {contentType:'image/jpeg'}));
    await assertFails(getBytes(ref(otherContext.storage(), referencePath)));
    await assertFails(uploadBytes(ref(ownerContext.storage(), `layout_plans/layout-owner/${id}/references/bad.html`), new Uint8Array([1]), {contentType:'text/html'}));
    await assertFails(uploadBytes(ref(ownerContext.storage(), pdfPath), new Uint8Array([1]), {contentType:'application/pdf'}));
    await assertSucceeds(uploadBytes(ref(staffContext.storage(), pdfPath), Buffer.from('%PDF-test'), {contentType:'application/pdf'}));
    await assertSucceeds(getBytes(ref(ownerContext.storage(), pdfPath)));
    await assertFails(getBytes(ref(otherContext.storage(), pdfPath)));
    await assertFails(uploadBytes(ref(staffContext.storage(), pdfPath), Buffer.from('%PDF-new'), {contentType:'application/pdf'}));
    console.log('PASS: layout request ownership, validation, atomic responses, immutable versions and private storage');
  } finally { await env.cleanup(); }
}
main().catch((error) => { console.error(error); process.exitCode = 1; });
