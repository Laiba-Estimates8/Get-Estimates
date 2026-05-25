import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

admin.initializeApp();
const db = admin.firestore();
const storage = admin.storage();

// Utility: build public-style download URL for the file. This works when
// the bucket/object is readable via default Storage rules or made public.
function publicUrl(bucket: string, path: string) {
  // Encode path segments for URL
  const encoded = encodeURIComponent(path);
  return `https://firebasestorage.googleapis.com/v0/b/${bucket}/o/${encoded}?alt=media`;
}

// onThumbnailCreated: listens for finalized storage objects and updates
// Firestore docs that reference the original (unresized) path.
export const onThumbnailCreated = functions.storage.object().onFinalize(async (object) => {
  const name = object.name;
  const bucket = object.bucket;
  if (!name || !bucket) {
    functions.logger.info('object missing name/bucket; skipping');
    return;
  }

  // Only process resized files placed under a thumbnails/ folder and that
  // include the _400x400 suffix we configured the extension to use.
  if (!name.includes('/thumbnails/') || !name.endsWith('_400x400.jpg')) {
    functions.logger.info(`ignoring object ${name}`);
    return;
  }

  functions.logger.info(`thumbnail finalized: ${name}`);

  // Derive dir and resized filename
  const parts = name.split('/');
  const thumbIndex = parts.indexOf('thumbnails');
  if (thumbIndex <= 0) {
    functions.logger.warn(`unexpected thumbnails path: ${name}`);
    return;
  }

  const dir = parts.slice(0, thumbIndex).join('/');
  const resizedFilename = parts.slice(thumbIndex + 1).join('/'); // e.g. image_400x400.jpg

  // Base filename without the _400x400 suffix and without any extension
  const baseMatch = resizedFilename.match(/^(.*)_400x400(?:\.[a-zA-Z0-9]+)$/);
  if (!baseMatch) {
    functions.logger.warn(`resized filename doesn't match expected pattern: ${resizedFilename}`);
    return;
  }
  const baseName = baseMatch[1];

  // Candidate original filenames (try common extensions).
  const candidateExts = ['.jpg', '.jpeg', '.png', '.webp', '.gif', '.heic'];
  const candidatePaths = candidateExts.map((ext) => `${dir}/${baseName}${ext}`);
  // Also try without extension in case admin stored filename without ext.
  candidatePaths.push(`${dir}/${baseName}`);

  let matched = false;

  // Try to find an inspiration_gallery document whose storagePath matches
  for (const candidate of candidatePaths) {
    try {
      const q = await db.collection('inspiration_gallery')
        .where('storagePath', '==', candidate)
        .limit(1)
        .get();
      if (!q.empty) {
        const doc = q.docs[0];
        const docRef = doc.ref;
        const resizedUrl = publicUrl(bucket, name);
        await docRef.update({ thumbnailUrl: resizedUrl });
        functions.logger.info(`thumbnailUrl updated for inspiration_gallery ${doc.id}: ${resizedUrl}`);
        matched = true;
        break;
      }
    } catch (e) {
      functions.logger.error('error querying inspiration_gallery', e);
    }
  }

  if (matched) return;

  // If no inspiration doc matched, scan products for images[] entries with
  // a storagePath matching one of the candidate original paths. This is a
  // fallback and may iterate products; keep a reasonable limit to avoid
  // excessive cost (you can increase if your products collection is small).
  // Implement products scanning with safe checks (done below)
  try {
    const productsSnap = await db.collection('products').limit(1000).get();
    for (const p of productsSnap.docs) {
      const data = p.data();
      const images = data['images'];
      if (!images || !Array.isArray(images)) continue;
      let found = false;
      for (const item of images) {
        if (!item) continue;
        // image entries may be strings or maps; check both
        if (typeof item === 'string') {
          // if admin stored storagePath as a direct string
          for (const candidate of candidatePaths) {
            if (item === candidate) {
              found = true;
              break;
            }
          }
        } else if (typeof item === 'object') {
          const sp = item['storagePath'] || item['path'] || item['storage'] || item['url'];
          if (sp && typeof sp === 'string') {
            for (const candidate of candidatePaths) {
              if (sp === candidate) {
                found = true;
                break;
              }
            }
          }
        }
        if (found) break;
      }
      if (found) {
        const resizedUrl = publicUrl(bucket, name);
        await p.ref.update({ thumbnailUrl: resizedUrl });
        functions.logger.info(`thumbnailUrl updated for product ${p.id}: ${resizedUrl}`);
        matched = true;
        break;
      }
    }
  } catch (e) {
    functions.logger.error('error scanning products for match', e);
  }

  if (!matched) {
    functions.logger.info(`no matching doc for ${name}`);
  }
});
