import { collection, doc, documentId, getDocs, limit, orderBy, query, runTransaction, serverTimestamp, startAfter } from 'firebase/firestore';
import { auth, db } from './config';
import { getMaterialPricing, patchProductMaterialPricing } from './services';
import { loadPushRecipients } from './pushNotifications';
import { estimateTotal, positiveNumber, productEstimateCategory } from '../utils/instantEstimation';

export async function loadInstantEstimationData() {
  const products = [];
  let cursor;
  do {
    const page = await getDocs(query(collection(db, 'products'), orderBy(documentId()), ...(cursor ? [startAfter(cursor)] : []), limit(400)));
    for (const item of page.docs) {
      const data = item.data();
      const row = { productId: item.id, title: data.title || 'Untitled design',
        categoryId: data.categoryId || '', category: data.categoryLabel || data.category || '',
        subCategoryId: data.subCategoryId || '', subCategory: data.subCategoryLabel || data.subCategory || '',
        imageUrl: data.thumbnailUrl || data.imageUrl || '', materialPricePerSqft: data.materialPricePerSqft ?? null,
        materialPricesByPillar: data.materialPricesByPillar || {} };
      if (productEstimateCategory(row) && !['draft', 'deleted', 'rejected', 'archived', 'inactive', 'trashed'].includes(String(data.status || '').toLowerCase())) products.push(row);
    }
    cursor = page.size === 400 ? page.docs.at(-1) : null;
  } while (cursor);
  const [pricing, homeowners] = await Promise.all([getMaterialPricing(), loadPushRecipients()]);
  return { products: products.sort((a, b) => a.title.localeCompare(b.title)), pricing, homeowners };
}
export async function saveInstantEstimate({ id, customer, title, notes, items }) {
  if (!auth.currentUser) throw new Error('Sign in to save this estimate.');
  if (!title.trim()) throw new Error('Enter an estimate title.');
  if (!customer?.name?.trim()) throw new Error('Select a homeowner or enter a customer name.');
  const totalPkr = estimateTotal(items);
  const ref = doc(db, 'admin_instant_estimates', id);
  await runTransaction(db, async (tx) => {
    const previous = await tx.get(ref);
    tx.set(ref, { schemaVersion: 1, title: title.trim().slice(0, 150), notes: notes.trim().slice(0, 2000),
      customer, items, totalPkr, currency: 'PKR', status: 'draft',
      createdBy: previous.data()?.createdBy || auth.currentUser.uid,
      createdAt: previous.data()?.createdAt || serverTimestamp(), updatedAt: serverTimestamp(),
      updatedBy: auth.currentUser.uid });
  });
  return id;
}
export async function listInstantEstimates() {
  const snapshot = await getDocs(query(collection(db, 'admin_instant_estimates'), orderBy('updatedAt', 'desc'), limit(50)));
  return snapshot.docs.map((item) => ({ ...item.data(), id: item.id }));
}
export async function saveInstantDesignRates(product, rates) {
  if (productEstimateCategory(product) === 'main_gate') {
    const pillars = { ...product.materialPricesByPillar };
    for (const key of ['with_ms_pillar', 'without_ms_pillar', 'automatic']) {
      if (String(rates[key] ?? '').trim()) pillars[key] = positiveNumber(rates[key], 'Price');
      else delete pillars[key];
    }
    if (!Object.keys(pillars).length) throw new Error('Enter at least one gate price.');
    await patchProductMaterialPricing(product.productId, { mode: 'mainGate', pillars });
  } else {
    await patchProductMaterialPricing(product.productId, { mode: 'legacy', legacyValue: positiveNumber(rates.rate, 'Rate per sq ft') });
  }
}
