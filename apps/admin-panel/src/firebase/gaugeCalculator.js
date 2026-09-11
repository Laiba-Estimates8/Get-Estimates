import { collection, doc, getDocs, limit, onSnapshot, orderBy, query, runTransaction, serverTimestamp } from 'firebase/firestore';
import { auth, db } from './config';
import { applyMaterialCharges, calculateAreaPrice, normalizeRunningFootConfig, validateGaugeConfig } from '../utils/gaugeCalculator';

const master = () => doc(db, 'gauge_calculator_config', 'master');
export function watchGaugeConfig(onValue, onError) {
  return onSnapshot(master(), (snapshot) => {
    try { onValue(snapshot.exists() ? validateGaugeConfig(normalizeRunningFootConfig(snapshot.data())) : null); }
    catch (error) { onError(error); }
  }, onError);
}
export async function saveGaugeConfig(config) {
  validateGaugeConfig(config);
  const uid = auth.currentUser?.uid;
  if (!uid) throw new Error('Sign in to manage settings.');
  await runTransaction(db, async (tx) => {
    const previous = await tx.get(master());
    if ((previous.data()?.revision ?? 0) !== config.revision) throw new Error('Settings changed in another session. Close settings and reopen to load the latest version.');
    const { categories, products, gauges, materials, rateOverrides } = config;
    const now = new Date().toISOString();
    const stamp = (rows, key) => rows.map((row) => ({ ...row, createdAt: previous.data()?.[key]?.find((old) => old.id === row.id)?.createdAt || now, updatedAt: now }));
    tx.set(master(), { schemaVersion: 1, calculationBasis: 'running_ft', revision: config.revision + 1, categories: stamp(categories, 'categories'), products: stamp(products, 'products'), gauges: stamp(gauges, 'gauges'), materials: stamp(materials, 'materials'), rateOverrides: stamp(rateOverrides, 'rateOverrides'), createdAt: previous.data()?.createdAt || serverTimestamp(), updatedAt: serverTimestamp(), updatedBy: uid });
  });
}
export async function saveGaugeCalculation(config, input, id) {
  input = applyMaterialCharges(config, input);
  const result = calculateAreaPrice(config, input);
  if (result.errors.length) throw new Error(result.errors.join(' '));
  const uid = auth.currentUser?.uid;
  if (!uid) throw new Error('Sign in to save a calculation.');
  // Stable caller ID makes a retry idempotent without creating duplicate history.
  const ref = doc(db, 'gauge_calculations', id);
  await runTransaction(db, async (tx) => {
    const previous = await tx.get(ref);
    if (previous.exists()) return;
    tx.set(ref, { schemaVersion: 1, currency: 'PKR', configRevision: config.revision, input, result, createdBy: uid, createdAt: serverTimestamp() });
  });
  return id;
}
export async function loadGaugeHistory() {
  const snapshot = await getDocs(query(collection(db, 'gauge_calculations'), orderBy('createdAt', 'desc'), limit(30)));
  return snapshot.docs.map((row) => ({ id: row.id, ...row.data() }));
}

export async function addGaugeMaterial(config, name, ratePerKg) {
  const trimmed = name.trim();
  if (config.materials.some((m) => m.name.trim().toLowerCase() === trimmed.toLowerCase())) throw new Error('A material with this name already exists. Edit it in Materials & rates.');
  const id = crypto.randomUUID();
  await saveGaugeConfig({ ...config, materials: [...config.materials, { id, name: trimmed, ratePerKg: Number(ratePerKg), currency: 'PKR', status: 'active' }] });
  return id;
}
