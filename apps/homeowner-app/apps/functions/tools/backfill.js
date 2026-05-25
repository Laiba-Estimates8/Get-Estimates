// Backfill script: finds inspiration_gallery docs where thumbnailUrl equals
// the placeholder imageUrl (i.e. not yet updated) and, if a resized thumbnail
// exists in Storage, updates thumbnailUrl to point to the resized file.
//
// IMPORTANT: Do NOT run this until you have deployed and tested the
// `onThumbnailCreated` function.

const admin = require('firebase-admin');

async function main() {
  admin.initializeApp();
  const db = admin.firestore();
  const bucket = admin.storage().bucket();

  const snap = await db.collection('inspiration_gallery').get();
  console.log(`scanning ${snap.size} inspiration_gallery docs`);

  const candidateExts = ['.jpg', '.jpeg', '.png', '.webp', '.gif', '.heic'];

  let updated = 0;
  for (const doc of snap.docs) {
    const data = doc.data();
    const thumbnailUrl = (data.thumbnailUrl || '').toString().trim();
    const imageUrl = (data.imageUrl || data.image || '').toString().trim();
    if (!thumbnailUrl || !imageUrl) continue;
    if (thumbnailUrl !== imageUrl) continue; // already backfilled

    // Determine storage path from imageUrl if possible. If imageUrl was the
    // storage public URL, extract the path after /o/ and decode.
    let storagePath = null;
    try {
      const m = imageUrl.match(/\/o\/(.*?)\?/);
      if (m) storagePath = decodeURIComponent(m[1]);
    } catch (e) {
      // ignore
    }

    if (!storagePath) {
      console.warn(`couldn't derive storage path for doc ${doc.id}`);
      continue;
    }

    // Build expected thumbnail path
    const parts = storagePath.split('/');
    const filename = parts.pop();
    const dir = parts.join('/');
    const baseMatch = filename.match(/^(.*)(?:\.[a-zA-Z0-9]+)$/);
    const baseName = baseMatch ? baseMatch[1] : filename;

    let found = false;
    for (const ext of candidateExts) {
      const thumbPath = `${dir}/thumbnails/${baseName}_400x400${ext}`;
      const file = bucket.file(thumbPath);
      try {
        const [exists] = await file.exists();
        if (exists) {
          const resizedUrl = `https://firebasestorage.googleapis.com/v0/b/${bucket.name}/o/${encodeURIComponent(thumbPath)}?alt=media`;
          await doc.ref.update({ thumbnailUrl: resizedUrl });
          console.log(`updated ${doc.id} -> ${resizedUrl}`);
          updated++;
          found = true;
          break;
        }
      } catch (e) {
        console.warn(`error checking ${thumbPath}: ${e}`);
      }
    }
    if (!found) {
      console.log(`no thumbnail found for ${doc.id}`);
    }
  }
  console.log(`done. updated ${updated} docs`);
}

if (require.main === module) {
  main().catch((e) => {
    console.error(e);
    process.exit(1);
  });
}
