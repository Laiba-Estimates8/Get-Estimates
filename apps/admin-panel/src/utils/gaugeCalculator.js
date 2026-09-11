export const CHARGES = [
  ['labour', 'Labour / Fabrication'], ['finishing', 'Finishing'], ['paint', 'Paint / Powder Coating'],
  ['accessories', 'Accessories'], ['installation', 'Installation'], ['transportation', 'Transportation'], ['other', 'Other Charges'],
];
export const UNIT_TO_FEET = { ft: 1, inch: 1 / 12, mm: 1 / 304.8, cm: 1 / 30.48 };
const positive = (n) => n !== '' && Number.isFinite(Number(n)) && Number(n) > 0;
const active = (row) => row?.status === 'active';
export function gaugesForCategory(config, categoryId) {
  const gauges = config?.gauges.filter(active) || [];
  const dedicated = gauges.filter((gauge) => gauge.categoryId === categoryId);
  return categoryId && config?.gauges.some((gauge) => gauge.categoryId === categoryId) ? dedicated : gauges.filter((gauge) => !gauge.categoryId);
}
// Resolve existing category-linked gauges without rewriting persisted settings.
export function gaugeMaterialId(config, gauge) {
  if (Object.hasOwn(gauge, 'materialId')) return gauge.materialId;
  const categoryMaterial = config?.categories.find((c) => c.id === gauge.categoryId)?.materialId;
  if (categoryMaterial) return categoryMaterial;
  return config?.materials.find((m) => m.name.trim().toLowerCase().replace(/[\s_-]/g, '') === 'mildsteel')?.id || '';
}
export function gaugesForMaterial(config, materialId) {
  if (!materialId) return [];
  return config?.gauges.filter((g) => active(g) && gaugeMaterialId(config, g) === materialId) || [];
}
// The owner corrected the existing gauge figures to kg per running foot.
// Normalize that earlier master shape once at the data boundary, never history.
export function normalizeRunningFootConfig(config) {
  if (!config) return null;
  if (config.calculationBasis && config.calculationBasis !== 'running_ft') throw new Error('Unsupported calculator measurement basis.');
  return { ...config, calculationBasis: 'running_ft', gauges: config.gauges?.map(({ weightPerSqft, ...gauge }) => ({
    ...gauge, weightPerFoot: Object.hasOwn(gauge, 'weightPerFoot') ? gauge.weightPerFoot : weightPerSqft,
  })) };
}
export function validateGaugeConfig(config) {
  if (!config || config.schemaVersion !== 1 || !Number.isSafeInteger(config.revision) || config.revision < 0) throw new Error('Unsupported calculator settings.');
  for (const key of ['categories', 'products', 'gauges', 'materials', 'rateOverrides']) {
    if (!Array.isArray(config[key]) || config[key].length > 200) throw new Error(`${key}: use at most 200 records.`);
    const ids = new Set();
    for (const row of config[key]) {
      if (!row.id || ids.has(row.id)) throw new Error(`${key}: missing or duplicate ID.`);
      ids.add(row.id);
      if (!['active', 'inactive'].includes(row.status)) throw new Error(`${key}: select an active/inactive status.`);
      if (key !== 'rateOverrides' && (!row.name?.trim() || row.name.length > 100)) throw new Error(`${key}: enter a name (maximum 100 characters).`);
    }
  }
  if (config.calculationBasis !== 'running_ft') throw new Error('Calculator settings must use running feet.');
  for (const row of config.gauges) {
    if (!positive(row.thicknessMm) || (row.weightPerFoot !== null && !positive(row.weightPerFoot))) throw new Error('Gauge thickness must be positive; weight must be positive or left unconfigured.');
    if (row.categoryId && !config.categories.some((c) => c.id === row.categoryId)) throw new Error('Select an existing gauge category.');
    if (Object.hasOwn(row, 'materialId') && !config.materials.some((m) => m.id === row.materialId)) throw new Error('Select an existing material for each gauge.');
  }
  for (const row of config.materials) if (!positive(row.ratePerKg) || row.currency !== 'PKR') throw new Error('Material rates must be greater than zero, in PKR.');
  for (const row of config.categories) if (row.materialId && !config.materials.some((m) => m.id === row.materialId)) throw new Error('Select an existing category material.');
  for (const row of config.products) if (!config.categories.some((c) => c.id === row.categoryId)) throw new Error('Each product needs an existing category.');
  const combinations = new Set();
  for (const row of config.rateOverrides) {
    if (!config.products.some((p) => p.id === row.productId) || !config.gauges.some((g) => g.id === row.gaugeId) || !config.materials.some((m) => m.id === row.materialId) || !positive(row.ratePerKg)) throw new Error('Each rate override needs a product, gauge, material and positive rate.');
    const key = `${row.productId}/${row.gaugeId}/${row.materialId}`;
    if (active(row) && combinations.has(key)) throw new Error('Only one active rate override is allowed per product, gauge and material.');
    if (active(row)) combinations.add(key);
  }
  return config;
}
export function calculateGaugePrice(config, input) {
  const errors = [];
  const product = config?.products.find((p) => p.id === input.productId && active(p));
  const category = config?.categories.find((c) => c.id === product?.categoryId && active(c));
  const gauge = gaugesForMaterial(config, input.materialId).find((g) => g.id === input.gaugeId);
  const material = config?.materials.find((m) => m.id === input.materialId && active(m));
  const override = config?.rateOverrides.find((r) => active(r) && r.productId === product?.id && r.gaugeId === gauge?.id && r.materialId === material?.id);
  const ratePerKg = Number(override?.ratePerKg ?? material?.ratePerKg);
  if (!product || !category) errors.push('Select an active product and category.');
  if (!gauge || !positive(gauge.weightPerFoot) || !positive(gauge.thicknessMm)) errors.push('Select an active gauge with valid thickness and weight per foot.');
  if (gauge?.weightPerFoot === null) errors.push(`Configure the kg/ft weight for ${gauge.name} in settings before calculating.`);
  if (!material || !positive(ratePerKg)) errors.push('Select a material with a configured rate greater than zero.');
  if (config?.calculationBasis !== 'running_ft' || input.calculationBasis !== 'running_ft') errors.push('Use running-foot settings and enter the running length.');
  for (const dimension of ['height', 'width']) {
    if ((input.lengthMode === 'frame_perimeter' || (input[dimension] !== undefined && input[dimension] !== '')) && !positive(input[dimension])) errors.push(`Enter a positive ${dimension} in feet.`);
  }
  if (input.lengthMode !== 'frame_perimeter' && !positive(input.length)) errors.push('Running length must be greater than zero.');
  if (!Number.isSafeInteger(Number(input.quantity)) || Number(input.quantity) < 1) errors.push('Quantity must be a whole number of at least 1.');
  if (input.lengthMode !== 'frame_perimeter' && !Object.hasOwn(UNIT_TO_FEET, input.lengthUnit)) errors.push('Select a valid length unit.');
  const costs = [...CHARGES.map(([key]) => [key, input.charges?.[key]]), ['discount', input.discount]];
  for (const [key, cost] of costs) {
    if (!cost || !(['labour', 'installation'].includes(key) ? ['fixed', 'percent', 'per_sqft'] : ['fixed', 'percent']).includes(cost.mode) || cost.value === '' || !Number.isFinite(Number(cost.value)) || Number(cost.value) < 0) errors.push(`Enter a valid non-negative ${key} amount.`);
    else if (cost.mode === 'per_sqft' && frameArea(input) === null) errors.push(`Enter dimensions for ${key} per sq ft.`);
    else if (key === 'discount' && cost.mode === 'percent' && Number(cost.value) > 100) errors.push('Discount cannot exceed 100%.');
  }
  if (errors.length) return { errors, ratePerKg: material && positive(ratePerKg) ? ratePerKg : null };
  const lengthPerPiece = input.lengthMode === 'frame_perimeter' ? 2 * (Number(input.height) + Number(input.width)) : Number(input.length) * UNIT_TO_FEET[input.lengthUnit];
  const totalLength = lengthPerPiece * Number(input.quantity);
  const totalWeight = totalLength * Number(gauge.weightPerFoot);
  const materialCost = totalWeight * ratePerKg;
  const charges = Object.fromEntries(CHARGES.map(([key]) => [key, Number(input.charges[key].value) * (input.charges[key].mode === 'per_sqft' ? frameArea(input) : input.charges[key].mode === 'percent' ? materialCost / 100 : 1)]));
  const additionalCost = Object.values(charges).reduce((a, b) => a + b, 0);
  const subtotal = materialCost + additionalCost;
  const discount = Number(input.discount.value) * (input.discount.mode === 'percent' ? subtotal / 100 : 1);
  if (discount > subtotal) return { errors: ['Discount cannot exceed the subtotal.'] };
  const finalPrice = subtotal - discount;
  const pricePerFoot = finalPrice / totalLength;
  if (![lengthPerPiece, totalLength, totalWeight, materialCost, subtotal, finalPrice, pricePerFoot].every(Number.isFinite) || totalLength <= 0 || subtotal > Number.MAX_SAFE_INTEGER / 100) return { errors: ['This length or cost exceeds the supported calculation range.'] };
  return { errors: [], lengthMode: input.lengthMode || 'manual', calculationBasis: 'running_ft', product, category, gauge, material, rateSource: override ? 'Product-specific rate' : 'Material master rate', ratePerKg, lengthPerPiece, totalLength, totalWeight, materialCost, charges, additionalCost, subtotal, discount, finalPrice, pricePerFoot };
}
export function createGaugeInput(config) {
  const product = config?.products.find((p) => active(p) && config.categories.some((c) => active(c) && c.id === p.categoryId));
  const materialId = config?.materials.find(active)?.id || '';
  return { calculationBasis: 'running_ft', productId: product?.id || '', gaugeId: gaugesForMaterial(config, materialId)[0]?.id || '', materialId, height: '', width: '', lengthMode: 'frame_perimeter', quantity: '1', charges: Object.fromEntries(CHARGES.map(([key]) => [key, { mode: 'fixed', value: '0' }])), discount: { mode: 'percent', value: '0' } };
}

export function frameArea(input) {
  if (!positive(input.height) || !positive(input.width) || !Number.isSafeInteger(Number(input.quantity)) || Number(input.quantity) < 1) return null;
  const area = Number(input.height) * Number(input.width) * Number(input.quantity);
  return Number.isFinite(area) && area > 0 ? area : null;
}

// Owner-approved area pricing. Existing master weightPerFoot figures are retained
// as a storage alias; the current UI interprets them as kg/sq ft.
export function isMildSteel(config, materialId) {
  const material = config?.materials.find(m => m.id === materialId);
  return !!material && (material.id === 'mild-steel' || material.name.trim().toLowerCase().replace(/[\s_-]/g, '') === 'mildsteel');
}
export function isWroughtIron(config, materialId) {
  const material = config?.materials.find(m => m.id === materialId);
  return !!material && (material.id === 'wrought-iron' || material.name.trim().toLowerCase().replace(/[\s_-]/g, '') === 'wroughtiron');
}
export function applyMaterialCharges(config, input) {
  input = { ...input, charges: { ...input.charges, installation: { mode: 'per_sqft', value: 500 } } };
  if (isWroughtIron(config, input.materialId)) return { ...input, charges: { ...input.charges, labour: { mode: 'per_sqft', value: 700 } } };
  if (!isMildSteel(config, input.materialId)) return input;
  return { ...input, charges: { ...input.charges, labour: { mode: 'per_sqft', value: 300 }, finishing: { mode: 'fixed', value: 15000 }, accessories: { mode: 'fixed', value: 22000 } } };
}
export function calculateAreaPrice(config, input) {
  input = applyMaterialCharges(config, input);
  const totalArea = frameArea(input);
  if (totalArea === null) return { errors: ['Enter positive height and width in feet and a whole-number quantity of at least 1.'], ratePerKg: config?.materials.find(m => m.id === input.materialId)?.ratePerKg ?? null };
  const result = calculateGaugePrice(config, { ...input, calculationBasis: 'running_ft', lengthMode: 'manual', length: Number(input.height) * Number(input.width), lengthUnit: 'ft' });
  if (result.errors.length) return { ...result, errors: result.errors.map(e => e.replaceAll('kg/ft', 'kg/sq ft').replaceAll('per foot', 'per sq ft')) };
  // Use the existing area snapshot contract (no calculationBasis, totalArea).
  // A separate marker distinguishes these from original legacy area estimates.
  const areaResult = { ...result, measurementBasis: 'area_sqft', totalArea, areaPerPiece: totalArea / Number(input.quantity), pricePerSqft: result.finalPrice / totalArea, gauge: { ...result.gauge, weightPerSqft: result.gauge.weightPerFoot } };
  for (const key of ['calculationBasis', 'lengthMode', 'lengthPerPiece', 'totalLength', 'pricePerFoot']) delete areaResult[key];
  delete areaResult.gauge.weightPerFoot;
  return areaResult;
}
