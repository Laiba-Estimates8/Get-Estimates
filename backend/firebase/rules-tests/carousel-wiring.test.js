const assert = require('node:assert/strict');
if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Emulator required');
const admin = require('../functions/node_modules/firebase-admin');
admin.initializeApp({projectId: 'demo-get-estimates'});
const media = require('../functions/lib/carousel_thumbnail');
const db = admin.firestore();
let changeDuringGeneration = false;
const source = db.doc('inspiration_gallery/carousel-wiring');
const storagePath = `carousel_thumbnails/v1/${'a'.repeat(64)}.webp`;
media.ensureCarouselThumbnail = async () => {
  if (changeDuringGeneration) await source.update({status: 'withdrawn'});
  return {carouselThumbnailReady: true, carouselThumbnail: {
    storagePath, url: `https://firebasestorage.googleapis.com/v0/b/get-estimates-pk.firebasestorage.app/o/${encodeURIComponent(storagePath)}?alt=media`,
    width: 400, height: 300, byteSize: 1000, contentVersion: 'test',
  }};
};
const feed = require('../functions/lib/inspiration_feed');
async function sync() {
  await feed.syncInspirationFeedFromGallery.run({params: {itemId: 'carousel-wiring'}, data: {
    before: {data: () => undefined}, after: {data: () => ({status: 'published'})},
  }});
}
(async () => {
  await source.set({status: 'published', title: 'Test', categoryId: 'space_designer', updatedAt: admin.firestore.Timestamp.now()});
  await sync();
  const ref = db.doc('inspiration_feed/gallery_carousel-wiring');
  assert.equal((await ref.get()).get('carouselThumbnailReady'), true);
  const projected = (await ref.get()).data();
  for (const categoryId of ['windows', 'architecture', 'main_gate']) {
    await db.doc(`inspiration_feed/excluded_${categoryId}`).set({...projected, categoryId});
  }
  await db.doc('inspiration_feed/excluded_not_ready').set({...projected, carouselThumbnailReady: false});
  await db.doc('inspiration_feed/space_second').set({...projected});
  for (const surface of ['homeowner_carousel', 'fabricator_carousel', 'designer_carousel']) {
    const result = await feed.listInspirationFeed.run({data: {surface}});
    assert.equal(result.schemaVersion, 3);
    const item = result.items.find(row => row.id === 'gallery_carousel-wiring');
    assert.ok(item);
    assert.ok(result.items.every(row => row.categoryId === 'space_designer'));
    assert.equal(result.items.some(row => row.id.startsWith('excluded_')), false);
    assert.equal(item.tileThumbnailUrl, item.thumbnailUrl);
    assert.equal(item.fallbackImageUrl, '');
    const firstPage = await feed.listInspirationFeed.run({data: {surface, pageSize: 1}});
    assert.equal(firstPage.totalCount, 2);
    assert.equal(firstPage.items.length, 1);
    assert.equal(firstPage.hasMore, true);
    const secondPage = await feed.listInspirationFeed.run({data: {
      surface, pageSize: 1, cursor: firstPage.nextCursor,
    }});
    assert.equal(secondPage.totalCount, 2);
    assert.equal(secondPage.hasMore, false);
    assert.notEqual(firstPage.items[0].id, secondPage.items[0].id);
    assert.ok(secondPage.items[0].thumbnailUrl);
  }
  await source.update({title: 'Updated'});
  await sync();
  assert.equal((await ref.get()).get('carouselThumbnailReady'), true);
  changeDuringGeneration = true;
  await sync();
  assert.equal((await ref.get()).get('carouselThumbnailReady'), false);
  await sync();
  assert.equal((await ref.get()).exists, false);
  console.log('PASS carousel publish/update generation, three role DTOs, readiness filtering and withdrawal race');
})().catch(error => {console.error(error); process.exitCode = 1;}).finally(() => admin.app().delete());
