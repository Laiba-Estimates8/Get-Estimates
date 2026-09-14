/* Default is read-only. --execute generates derivatives for active published sources. */
const admin = require('firebase-admin');
const {ensureCarouselThumbnail, carouselSourceCandidates} = require('../lib/carousel_thumbnail');
admin.initializeApp({projectId: 'get-estimates-pk'});
const execute = process.argv.includes('--execute');
const onlyMissing = process.argv.includes('--only-missing');
const limitArg = process.argv.find(x => x.startsWith('--limit='));
const limit = limitArg ? Number(limitArg.split('=')[1]) : Infinity;

(async () => {
  const db = admin.firestore();
  const feed = await db.collection('inspiration_feed').get();
  const docs = feed.docs.filter(doc => !onlyMissing || doc.get('carouselThumbnailReady') !== true).slice(0, limit);
  const refs = [...new Map(docs.map(doc => {
    const row = doc.data();
    const collection = row.sourceKind === 'gallery' ? 'inspiration_gallery' : 'products';
    return [`${collection}/${row.sourceId}`, db.doc(`${collection}/${row.sourceId}`)];
  })).values()];
  const sources = new Map();
  for (let i = 0; i < refs.length; i += 100) {
    for (const source of await db.getAll(...refs.slice(i, i + 100))) {
      sources.set(source.ref.path, source);
    }
  }
  const totals = {execute, scanned: 0, eligible: 0, ready: 0, unavailable: 0, skipped: 0, failed: 0};
  async function processDoc(doc) {
    totals.scanned++;
    const record = doc.data();
    const collection = record.sourceKind === 'gallery' ? 'inspiration_gallery' :
      record.sourceKind === 'product' ? 'products' : '';
    if (!collection || !record.sourceId) {totals.skipped++; return;}
    const source = sources.get(`${collection}/${record.sourceId}`);
    const data = source.data() || {};
    if (!source.exists || !['', 'active', 'published'].includes(String(data.status || '').toLowerCase())) {
      if (execute) await doc.ref.update({carouselThumbnailReady: false});
      totals.skipped++; return;
    }
    if (carouselSourceCandidates(data).length) totals.eligible++;
    if (!execute) return;
    try {
      const thumbnail = await ensureCarouselThumbnail(data);
      await db.runTransaction(async tx => {
        const current = await tx.get(source.ref);
        if (!current.updateTime?.isEqual(source.updateTime)) throw new Error('source-changed');
        tx.update(doc.ref, thumbnail);
      });
      if (thumbnail.carouselThumbnailReady) totals.ready++;
      else totals.unavailable++;
    } catch (error) {
      totals.failed++;
      console.log(JSON.stringify({id: doc.id, errorCode: error.code || 'generation-failed'}));
    }
  }
  for (let i = 0; i < docs.length; i += 8) {
    await Promise.all(docs.slice(i, i + 8).map(processDoc));
    if (i % 40 === 0) console.log(JSON.stringify(totals));
  }
  console.log(JSON.stringify(totals));
  if (totals.failed) process.exitCode = 1;
})().catch(error => {console.error(error.code || error.message); process.exitCode = 1;});
