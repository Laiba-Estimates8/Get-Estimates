import {execFileSync} from 'node:child_process';

// Explicitly approved legacy-object migration. Dry-run by default. Never print
// bearer tokens; retain a verified private copy before removing a public object.
const apply = process.argv.includes('--apply');
const project = 'get-estimates-pk';
const bucket = `${project}.firebasestorage.app`;
const prefix = 'inspiration_gallery/2m9IRLNo7O0lcCfuPxHw/drafts/';
const token = execFileSync('gcloud', ['auth', 'print-access-token'], {encoding: 'utf8'}).trim();
async function request(url, options = {}) {
  const response = await fetch(url, {...options, signal: AbortSignal.timeout(60000),
    headers: {Authorization: `Bearer ${token}`, 'Content-Type': 'application/json', ...options.headers}});
  if (!response.ok) throw new Error(`Migration request failed: HTTP ${response.status}`);
  return response.status === 204 ? null : response.json();
}
const objectUrl = name => `https://storage.googleapis.com/storage/v1/b/${bucket}/o/${encodeURIComponent(name)}`;
const inventory = await request(`https://storage.googleapis.com/storage/v1/b/${bucket}/o?prefix=${encodeURIComponent(prefix)}`);
if (inventory.nextPageToken) throw new Error('Unexpected additional storage page; refusing partial inventory.');
const objects = inventory.items ?? [];
const referenced = new Set();
function scan(value) {
  if (typeof value === 'string') {
    let decoded;
    try { decoded = decodeURIComponent(value); } catch { return; }
    for (const object of objects) if (decoded.includes(object.name)) referenced.add(object.name);
  } else if (value && typeof value === 'object') {
    for (const child of Object.values(value)) scan(child);
  }
}
for (const collection of ['products', 'inspiration_gallery', 'inspiration_feed', 'product_drafts', 'drafts']) {
  let page = '';
  let count = 0;
  do {
    const url = new URL(`https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/documents/${collection}`);
    url.searchParams.set('pageSize', '1000');
    if (page) url.searchParams.set('pageToken', page);
    const result = await request(url);
    for (const document of result.documents ?? []) { scan(document.fields); count++; }
    page = result.nextPageToken ?? '';
  } while (page);
  console.log(JSON.stringify({collection, count, operation: 'read-only-reference-scan'}));
}
if (referenced.size) throw new Error('Legacy draft objects are still referenced; refusing to move them.');
for (const source of objects) {
  const destination = `private_catalog_quarantine/${source.name}`;
  if (!apply) {
    console.log(JSON.stringify({action: 'would-quarantine', source: source.name, destination, generation: source.generation}));
    continue;
  }
  const copyUrl = `${objectUrl(source.name)}/copyTo/b/${bucket}/o/${encodeURIComponent(destination)}?ifSourceGenerationMatch=${source.generation}&ifGenerationMatch=0`;
  const copied = await request(copyUrl, {method: 'POST', body: JSON.stringify({
    contentType: source.contentType, cacheControl: 'private,no-store', metadata: {},
  })});
  const privateCopy = await request(`${objectUrl(destination)}?ifMetagenerationMatch=${copied.metageneration}`, {
    method: 'PATCH', body: JSON.stringify({metadata: {firebaseStorageDownloadTokens: null}, cacheControl: 'private,no-store'}),
  });
  if (privateCopy.md5Hash !== source.md5Hash || privateCopy.size !== source.size ||
      privateCopy.metadata?.firebaseStorageDownloadTokens) throw new Error('Private backup verification failed. Source retained.');
  await request(`${objectUrl(source.name)}?ifGenerationMatch=${source.generation}`, {method: 'DELETE'});
  console.log(JSON.stringify({action: 'quarantined', source: source.name, destination,
    sourceGeneration: source.generation, backupGeneration: privateCopy.generation, md5Hash: privateCopy.md5Hash}));
}
