import test from 'node:test';
import assert from 'node:assert/strict';
import { createGaugeCalculatorDefaults } from '../data/gaugeCalculatorDefaults.js';
import { applyMaterialCharges, calculateAreaPrice, calculateGaugePrice, frameArea, createGaugeInput, gaugesForMaterial, normalizeRunningFootConfig, validateGaugeConfig } from './gaugeCalculator.js';
const setup = () => { const config = createGaugeCalculatorDefaults(); return { config, input: { ...createGaugeInput(config), lengthMode: 'manual', lengthUnit: 'ft', length: '10' } }; };
const close = (actual, expected) => assert.ok(Math.abs(actual - expected) < 1e-8, `${actual} != ${expected}`);
test('height and width describe size in feet without changing material running-length pricing', () => {
  const { config, input } = setup();
  const baseline = calculateGaugePrice(config, input);
  const sized = calculateGaugePrice(config, { ...input, height: '7', width: '4' });
  assert.deepEqual(sized.errors, []);
  assert.equal(sized.totalWeight, baseline.totalWeight);
  assert.equal(sized.finalPrice, baseline.finalPrice);
  for (const patch of [{ height: '-1' }, { width: '0' }, { height: Infinity }]) {
    assert.ok(calculateGaugePrice(config, { ...input, ...patch }).errors.length);
  }
});
test('material controls available gauges across product categories and rejects mismatched prices', () => {
  const { config, input } = setup();
  assert.deepEqual(gaugesForMaterial(config, 'mild-steel').map(g => g.name), ['16 Gauge', '14 Gauge', '12 Gauge', '10 Gauge']);
  assert.deepEqual(gaugesForMaterial(config, 'wrought-iron').map(g => [g.name, g.thicknessMm]), [['2 Sutar', 6], ['4 Sutar', 12]]);
  assert.ok(calculateGaugePrice(config, { ...input, materialId: 'wrought-iron' }).errors.length);
  config.gauges.find(g => g.id === 'wrought-iron-2-sutar').weightPerFoot = 0.25;
  const result = calculateGaugePrice(config, { ...input, materialId: 'wrought-iron', gaugeId: 'wrought-iron-2-sutar' });
  assert.deepEqual(result.errors, []);
  assert.equal(result.materialCost, 1000);
  config.materials.push({ id: 'new', name: 'New material', ratePerKg: 500, currency: 'PKR', status: 'active' });
  assert.deepEqual(gaugesForMaterial(config, 'new'), []);
  config.gauges[0].materialId = 'new';
  assert.equal(gaugesForMaterial(config, 'new')[0].id, 'gauge-16');
  assert.equal(gaugesForMaterial(config, 'mild-steel').length, 3);
  config.gauges[0].status = 'inactive';
  assert.deepEqual(gaugesForMaterial(config, 'new'), []);
});
test('legacy master resolves material links without rewriting data and validates new links', () => {
  const { config } = setup();
  for (const gauge of config.gauges) delete gauge.materialId;
  const before = structuredClone(config);
  assert.equal(gaugesForMaterial(config, 'mild-steel').length, 4);
  assert.equal(gaugesForMaterial(config, 'wrought-iron').length, 2);
  assert.deepEqual(config, before);
  config.gauges[0].materialId = 'missing';
  assert.throws(() => validateGaugeConfig(config), /existing material/);
});
test('10 running feet at 1.125 kg/ft and PKR 300/kg costs PKR 3,375', () => {
  const { config, input } = setup();
  const r = calculateGaugePrice(config, input);
  assert.deepEqual(r.errors, []); assert.equal(r.totalLength, 10); assert.equal(r.totalWeight, 11.25);
  assert.equal(r.materialCost, 3375); assert.equal(r.pricePerFoot, 337.5);
  assert.equal(r.totalArea, undefined); assert.equal(r.calculationBasis, 'running_ft');
  input.charges.labour.value = 1500; input.charges.finishing.value = 800; input.charges.accessories.value = 500;
  assert.equal(calculateGaugePrice(config, input).finalPrice, 6175);
});
test('unit conversion and quantity scale running length, never area', () => {
  const { config, input } = setup();
  for (const [lengthUnit, length] of [['ft', 10], ['inch', 120], ['mm', 3048], ['cm', 304.8]]) {
    const r = calculateGaugePrice(config, { ...input, lengthUnit, length, quantity: 3 });
    close(r.totalLength, 30); close(r.totalWeight, 33.75); close(r.materialCost, 10125);
  }
});
test('configured weights and product-specific rates are authoritative', () => {
  const { config, input } = setup(); config.gauges[0].weightPerFoot = 2;
  config.rateOverrides.push({ id: 'special', productId: input.productId, gaugeId: input.gaugeId, materialId: input.materialId, ratePerKg: 400, status: 'active' });
  assert.equal(calculateGaugePrice(config, input).materialCost, 8000);
  config.rateOverrides[0].status = 'inactive'; assert.equal(calculateGaugePrice(config, input).materialCost, 6000);
});
test('percentage charges use material cost, and discount uses subtotal', () => {
  const { config, input } = setup(); input.charges.labour = { mode: 'percent', value: 10 }; input.charges.paint.value = 87.5; input.discount = { mode: 'percent', value: 10 };
  const r = calculateGaugePrice(config, input); assert.equal(r.subtotal, 3800); assert.equal(r.discount, 380); assert.equal(r.finalPrice, 3420);
  input.discount.value = 100; assert.equal(calculateGaugePrice(config, input).finalPrice, 0);
});
test('invalid lengths, quantities, units and absent records never yield prices', () => {
  const { config, input } = setup();
  for (const patch of [{ length: 0 }, { length: -1 }, { length: '' }, { length: Infinity }, { quantity: 1.5 }, { quantity: 0 }, { lengthUnit: 'm' }, { gaugeId: '' }, { productId: '' }, { materialId: '' }, { length: 1e300 }, { calculationBasis: undefined }]) {
    const r = calculateGaugePrice(config, { ...input, ...patch }); assert.ok(r.errors.length); assert.equal(r.finalPrice, undefined);
  }
  config.gauges[0].status = 'inactive'; assert.ok(calculateGaugePrice(config, input).errors.length);
});
test('invalid charges and excessive discounts are rejected', () => {
  const { config, input } = setup();
  for (const discount of [{ mode: 'percent', value: 101 }, { mode: 'fixed', value: 9000 }, { mode: 'fixed', value: -1 }, { mode: 'fixed', value: '' }]) assert.ok(calculateGaugePrice(config, { ...input, discount }).errors.length);
  input.charges.other.value = NaN; assert.ok(calculateGaugePrice(config, input).errors.length);
});
test('configuration validation rejects missing references, duplicate rates and invalid weights', () => {
  const { config, input } = setup(); assert.equal(validateGaugeConfig(config), config);
  config.gauges[0].weightPerFoot = 0; assert.throws(() => validateGaugeConfig(config)); config.gauges[0].weightPerFoot = 1;
  config.products[0].categoryId = 'missing'; assert.throws(() => validateGaugeConfig(config)); config.products[0].categoryId = 'gates';
  const rate = { productId: input.productId, gaugeId: input.gaugeId, materialId: input.materialId, ratePerKg: 300, status: 'active' };
  config.rateOverrides = [{ ...rate, id: 'a' }, { ...rate, id: 'b' }]; assert.throws(() => validateGaugeConfig(config));
});
test('owner-directed legacy master correction preserves figures and prefers explicit kg/ft', () => {
  const { config } = setup(); const legacy = structuredClone(config); delete legacy.calculationBasis;
  for (const g of legacy.gauges) { g.weightPerSqft = g.weightPerFoot; delete g.weightPerFoot; }
  const normalized = normalizeRunningFootConfig(legacy);
  validateGaugeConfig(normalized); assert.equal(normalized.gauges[0].weightPerFoot, 1.125);
  assert.equal(normalized.gauges[0].weightPerSqft, undefined);
  assert.equal(legacy.gauges[0].weightPerSqft, 1.125);
  legacy.gauges[0].weightPerFoot = 2; assert.equal(normalizeRunningFootConfig(legacy).gauges[0].weightPerFoot, 2);
  assert.deepEqual(normalizeRunningFootConfig(normalized), normalized);
});
test('wrought iron has only 2 and 4 Sutar, preserves mappings and blocks unknown weights', async () => {
  const { addWroughtIronConfig } = await import('../data/gaugeCalculatorDefaults.js');
  const { gaugesForCategory } = await import('./gaugeCalculator.js');
  const config = createGaugeCalculatorDefaults();
  validateGaugeConfig(config);
  assert.deepEqual(gaugesForCategory(config, 'wrought-iron').map(g => [g.name, g.thicknessMm]), [['2 Sutar', 6], ['4 Sutar', 12]]);
  assert.equal(gaugesForCategory(config, 'gates').length, 4);
  assert.deepEqual(addWroughtIronConfig(config), config);
  const input = { ...createGaugeInput(config), height: '1', width: '2', productId: 'wrought-iron-product', gaugeId: 'wrought-iron-2-sutar', materialId: 'wrought-iron' };
  assert.ok(calculateGaugePrice(config, input).errors.some(e => e.includes('Configure the kg/ft')));
  assert.ok(calculateGaugePrice(config, { ...input, gaugeId: 'gauge-16' }).errors.length);
  config.gauges.find(g => g.id === input.gaugeId).weightPerFoot = 0.25;
  assert.equal(calculateGaugePrice(config, input).materialCost, 600);
  for (const gauge of config.gauges.filter(g => g.categoryId === 'wrought-iron')) gauge.status = 'inactive';
  assert.deepEqual(gaugesForCategory(config, 'wrought-iron'), []);
});

test('frame perimeter ignores stale manual length and scales weight and price with quantity', () => {
  const config = createGaugeCalculatorDefaults();
  const input = { ...createGaugeInput(config), height: '12', width: '12', length: '21' };
  const r = calculateGaugePrice(config, input);
  assert.deepEqual(r.errors, []);
  assert.equal(r.lengthPerPiece, 48);
  assert.equal(r.totalWeight, 54);
  assert.equal(r.materialCost, 16200);
  assert.equal(calculateGaugePrice(config, { ...input, quantity: 2 }).totalLength, 96);
  for (const patch of [{ height: '' }, { width: undefined }, { height: 0 }, { width: -1 }, { height: Infinity }]) {
    assert.ok(calculateGaugePrice(config, { ...input, ...patch }).errors.length);
  }
});

test('displayed square footage uses height times width and quantity', () => {
  assert.equal(frameArea({ height: 12, width: 12, quantity: 1 }), 144);
  assert.equal(frameArea({ height: 12, width: 12, quantity: 2 }), 288);
  assert.equal(frameArea({ height: '', width: 12, quantity: 1 }), null);
  assert.equal(frameArea({ height: 1e300, width: 1e300, quantity: 1 }), null);
});

test('area pricing: 6 by 20 at 1.5 kg/sq ft and Rs300/kg gives 180kg and Rs54000', () => {
 const config = createGaugeCalculatorDefaults();
 const input = { ...createGaugeInput(config), gaugeId: 'gauge-14', height: '6', width: '20' };
 const r = calculateAreaPrice(config, input);
 assert.deepEqual(r.errors, []);
 assert.equal(r.totalArea, 120); assert.equal(r.totalWeight, 180); assert.equal(r.materialCost, 54000);
 assert.equal(r.pricePerSqft, 187000 / 120); assert.equal(r.totalLength, undefined);
 assert.equal(r.gauge.weightPerSqft, 1.5); assert.equal(r.calculationBasis, undefined);
 assert.equal(calculateAreaPrice(config, { ...input, quantity: 2 }).totalWeight, 360);
 assert.ok(calculateAreaPrice(config, { ...input, width: '' }).errors.length);
});

test('labour per sq ft multiplies total area including quantity before discount', () => {
 const config = createGaugeCalculatorDefaults();
 const input = { ...createGaugeInput(config), gaugeId: 'gauge-14', height: '6', width: '20' };
 input.charges.labour = { mode: 'per_sqft', value: 300 };
 const r = calculateAreaPrice(config, input);
 assert.deepEqual(r.errors, []);
 assert.equal(r.charges.labour, 36000); assert.equal(r.finalPrice, 187000);
 assert.equal(calculateAreaPrice(config, { ...input, quantity: 2 }).charges.labour, 72000);
 input.discount = { mode: 'percent', value: 10 };
 assert.equal(calculateAreaPrice(config, input).finalPrice, 168300);
});

test('Mild Steel finishing and accessories are fixed per order; other materials keep entered charges', () => {
 const config = createGaugeCalculatorDefaults();
 const input = { ...createGaugeInput(config), height: 6, width: 20, quantity: 2 };
 input.charges.finishing = { mode: 'percent', value: 99 };
 input.charges.accessories = { mode: 'fixed', value: 1 };
 const r = calculateAreaPrice(config, input);
 assert.equal(r.charges.finishing, 15000); assert.equal(r.charges.accessories, 22000);
 assert.equal(calculateAreaPrice(config, { ...input, quantity: 1 }).charges.finishing, 15000);
 config.materials[0].name = 'Other metal'; config.materials[0].id = 'other-metal';
 for (const g of config.gauges) if (g.materialId === 'mild-steel') g.materialId = 'other-metal';
 const other = calculateAreaPrice(config, { ...input, materialId: 'other-metal' });
 assert.equal(other.charges.accessories, 1);
 assert.equal(other.charges.finishing, other.materialCost * 0.99);
});

test('Wrought Iron labour is Rs700 per sq ft without changing other charges or Mild Steel labour', () => {
 const config = createGaugeCalculatorDefaults();
 const input = { ...createGaugeInput(config), materialId: 'wrought-iron', gaugeId: 'wrought-iron-2-sutar', height: 6, width: 20 };
 input.charges.labour = { mode: 'per_sqft', value: 300 };
 input.charges.finishing = { mode: 'fixed', value: 1200 };
 input.charges.accessories = { mode: 'fixed', value: 2300 };
 const resolved = applyMaterialCharges(config, input);
 assert.deepEqual(resolved.charges.labour, { mode: 'per_sqft', value: 700 });
 assert.deepEqual(resolved.charges.finishing, input.charges.finishing);
 assert.deepEqual(resolved.charges.accessories, input.charges.accessories);
 config.gauges.find(g => g.id === input.gaugeId).weightPerFoot = 1;
 assert.equal(calculateAreaPrice(config, input).charges.labour, 84000);
 assert.equal(calculateAreaPrice(config, { ...input, quantity: 2 }).charges.labour, 168000);
 assert.equal(applyMaterialCharges(config, { ...input, materialId: 'mild-steel' }).charges.labour.value, 300);
 assert.equal(input.charges.labour.value, 300);
});

test('Mild Steel always resolves labour to Rs300/sq ft including stale fixed-charge inputs', () => {
 const config = createGaugeCalculatorDefaults();
 const input = { ...createGaugeInput(config), height: 6, width: 20 };
 input.charges.labour = { mode: 'fixed', value: 700 };
 assert.deepEqual(applyMaterialCharges(config, input).charges.labour, { mode: 'per_sqft', value: 300 });
 assert.equal(calculateAreaPrice(config, input).charges.labour, 36000);
 assert.equal(calculateAreaPrice(config, { ...input, quantity: 2 }).charges.labour, 72000);
 assert.equal(applyMaterialCharges(config, { ...input, materialId: 'wrought-iron' }).charges.labour.value, 700);
});

test('installation charges Rs500 per total square foot for each material and includes quantity', () => {
 const config = createGaugeCalculatorDefaults();
 const input = { ...createGaugeInput(config), height: 6, width: 20 };
 const before = structuredClone(input);
 assert.deepEqual(applyMaterialCharges(config, input).charges.installation, { mode: 'per_sqft', value: 500 });
 assert.equal(calculateAreaPrice(config, input).charges.installation, 60000);
 assert.equal(calculateAreaPrice(config, { ...input, quantity: 2 }).charges.installation, 120000);
 config.gauges.find(g => g.id === 'wrought-iron-2-sutar').weightPerFoot = 1;
 const wrought = calculateAreaPrice(config, { ...input, materialId: 'wrought-iron', gaugeId: 'wrought-iron-2-sutar' });
 assert.equal(wrought.charges.installation, 60000);
 assert.equal(wrought.charges.labour, 84000);
 assert.deepEqual(input, before);
});
