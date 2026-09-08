import {execFileSync} from 'node:child_process';

// Read-only: include implicit layout gating, not just explicit lock flags.
const token = execFileSync('gcloud', ['auth', 'print-access-token'], {encoding: 'utf8'}).trim();
function decode(value) {
  if (value.stringValue !== undefined) return value.stringValue;
  if (value.booleanValue !== undefined) return value.booleanValue;
  if (value.integerValue !== undefined) return Number(value.integerValue);
  if (value.arrayValue) return (value.arrayValue.values ?? []).map(decode);
  if (value.mapValue) return Object.fromEntries(Object.entries(value.mapValue.fields ?? {}).map(([k, v]) => [k, decode(v)]));
  return null;
}
for (const collection of ['products', 'inspiration_gallery']) {
  let page = '';
  const summary = {collection, total: 0, architecture: 0, explicitLocked: 0, layoutKinds: 0, multiImageArchitecture: 0};
  do {
    const url = new URL(`https://firestore.googleapis.com/v1/projects/get-estimates-pk/databases/(default)/documents/${collection}`);
    url.searchParams.set('pageSize', '1000');
    if (page) url.searchParams.set('pageToken', page);
    const response = await fetch(url, {headers: {Authorization: `Bearer ${token}`}, signal: AbortSignal.timeout(60000)});
    if (!response.ok) throw new Error(`Inventory failed: HTTP ${response.status}`);
    const result = await response.json();
    for (const doc of result.documents ?? []) {
      const row = Object.fromEntries(Object.entries(doc.fields ?? {}).map(([k, v]) => [k, decode(v)]));
      summary.total++;
      const arch = [row.categoryId, row.category, ...(row.tags ?? [])].some(v => ['architecture', 'home_category:architecture'].includes(String(v).toLowerCase()));
      if (arch) summary.architecture++;
      const images = Array.isArray(row.images) ? row.images : [];
      if (row.lockedUntilPurchase === true || row.architectureLayoutLocked?.includes(true) || images.some(i => i?.lockedUntilPurchase === true)) summary.explicitLocked++;
      if (row.architectureImageKinds?.includes('layout_plan') || images.some(i => i?.architectureImageKind === 'layout_plan')) summary.layoutKinds++;
      if (arch && Math.max(images.length, row.imageUrls?.length ?? 0, row.imageCodes?.length ?? 0) > 1) summary.multiImageArchitecture++;
    }
    page = result.nextPageToken ?? '';
  } while (page);
  console.log(JSON.stringify(summary));
}
