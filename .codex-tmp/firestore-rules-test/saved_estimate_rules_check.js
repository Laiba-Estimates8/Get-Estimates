const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const { doc, setDoc, serverTimestamp } = require('firebase/firestore');

async function main() {
  const uid = 'G2M2zKsAEyWqDfibLu4SJclomro1';
  const designId = 'main-gate-estimate-1783597296741';
  const docId = `${uid}_${designId}`;
  const rules = fs.readFileSync(
    path.resolve(__dirname, '../../firestore.rules'),
    'utf8',
  );

  const testEnv = await initializeTestEnvironment({
    projectId: 'rules-check-get-estimates',
    firestore: { rules },
  });

  try {
    const authedDb = testEnv.authenticatedContext(uid).firestore();
    const guestDb = testEnv.unauthenticatedContext().firestore();

    const payload = {
      type: 'Main Gate',
      lengthText: '10ft',
      heightText: '7ft',
      pillarOption: 'With MS Pillar',
      total: 1050.0,
      materialPricePerSqft: 15.0,
      previewImageAsset:
        'https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/drafts%2FLyHNF1eoMXL0IoCcT809%2Fgallery%2F3_main_view.webp?alt=media&token=f66c7184-ea47-4c7b-9f9f-23710f196a4d',
      userId: uid,
      designId,
      title: 'New Door',
      updatedAt: serverTimestamp(),
      createdAt: serverTimestamp(),
      folderIconId: 'folder_rounded',
    };

    console.log('Testing authenticated saved_estimates create...');
    await assertSucceeds(
      setDoc(doc(authedDb, 'saved_estimates', docId), payload, { merge: true }),
    );
    console.log('Authenticated create: ALLOWED');

    console.log('Testing unauthenticated saved_estimates create...');
    await assertFails(
      setDoc(doc(guestDb, 'saved_estimates', docId), payload, { merge: true }),
    );
    console.log('Unauthenticated create: DENIED');
  } finally {
    await testEnv.cleanup();
  }
}

main().catch((error) => {
  console.error('Rules test failed:', error);
  process.exitCode = 1;
});
