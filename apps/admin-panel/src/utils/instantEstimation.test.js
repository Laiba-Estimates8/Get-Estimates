import test from 'node:test';
import assert from 'node:assert/strict';
import { calculateInstantLine, estimateTotal, productEstimateCategory } from './instantEstimation.js';
const input = { id: 'line', category: 'main_gate', width: '10', height: '6', quantity: '2', pillar: 'without_ms_pillar', automatic: true };
const gate = { productId: 'gate', title: 'Gate', categoryId: 'main_gate', materialPricePerSqft: 9999, materialPricesByPillar: { without_ms_pillar: 100, automatic: 25000 } };
test('gate automation is fixed per gate, not per square foot', () => {
  assert.equal(calculateInstantLine(input, gate).totalPkr, (60 * 100 + 25000) * 2);
});
test('missing selected pillar or automation price does not use a different rate', () => {
  assert.throws(() => calculateInstantLine({ ...input, pillar: 'with_ms_pillar' }, gate), /Saved design rate/);
  assert.throws(() => calculateInstantLine(input, { ...gate, materialPricesByPillar: { without_ms_pillar: 100 } }), /automation price/);
});
test('area calculation applies quantity and keeps its price snapshot', () => {
  const product = { productId: 'c', title: 'Ceiling', categoryId: 'ceilings', materialPricePerSqft: 125 };
  const line = calculateInstantLine({ ...input, category: 'ceilings' }, product);
  product.materialPricePerSqft = 250;
  assert.equal(line.totalPkr, 15000);
  assert.throws(() => calculateInstantLine({ ...input, category: 'room_door' }, product), /this category/);
});
test('invalid dimensions, fractional quantities and nonfinite prices are rejected', () => {
  for (const width of ['', '0', '-1', 'Infinity', '1001']) assert.throws(() => calculateInstantLine({ ...input, width }, gate));
  for (const quantity of [0, 1.5, 101]) assert.throws(() => calculateInstantLine({ ...input, quantity }, gate));
  assert.throws(() => estimateTotal([]));
  assert.throws(() => estimateTotal([{ totalPkr: NaN }]));
});
test('window estimate uses existing material calculation and brand discount', () => {
  const pricing = { baseInstallationFeePkr: 100, hardwarePkrSqft: 80, labourPkrSqft: 80, aluminumBrandDiscounts: { chawla: 25 },
    aluminumSectionPricesV2: [{ brandId: 'chawla', glazing: 'Single Glaze', gauge: '0.9mm', operation: 'Sliding', formulaType: 'PERIMETER', pricePerSqft: 100, active: true }],
    aluminumColorAddonRowsV2: [], glassRateRowsV2: [], aluminumRates: {}, glassPricing: {}, aluminumColorAddons: {} };
  const line = calculateInstantLine({ ...input, category: 'windows', width: 2, height: 3, quantity: 2, materialType: 'Aluminum', company: 'Chawla', operation: 'sliding_window', glazing: '0', gauge: '0.9mm', frameColor: '0', glassColor: '0', glassThickness: '6mm', glassType: 'Non-Tempered', mesh: true }, null, pricing);
  assert.equal(line.totalPkr, 2540);
});
test('category mapping distinguishes doors and excludes architecture', () => {
  assert.equal(productEstimateCategory({ category: 'Entrance Doors' }), 'entrance_door');
  assert.equal(productEstimateCategory({ categoryId: 'room_door' }), 'room_door');
  assert.equal(productEstimateCategory({ category: 'Architecture' }), null);
});

test('tempered glass uses its configured rate and supports legacy Tampered spelling', () => {
  const pricing = { baseInstallationFeePkr: 0, hardwarePkrSqft: 0, labourPkrSqft: 0,
    aluminumSectionPricesV2: [], aluminumColorAddonRowsV2: [], aluminumRates: {}, glassPricing: {}, aluminumColorAddons: {},
    glassRateRowsV2: [{ active: true, glassCode: 'SG-T-6-CLEAR', pricePerSft: 200 }, { active: true, glassCode: 'SG-NT-6-CLEAR', pricePerSft: 100 }] };
  const window = { ...input, category: 'windows', quantity: 1, materialType: 'Aluminum', company: 'Chawla', operation: 'fixed_window', glazing: '0', frameColor: '0', glassColor: '0', glassThickness: '6mm' };
  assert.equal(calculateInstantLine({ ...window, glassType: 'Tempered' }, null, pricing).totalPkr, 12000);
  assert.equal(calculateInstantLine({ ...window, glassType: 'Tampered' }, null, pricing).totalPkr, 12000);
  assert.equal(calculateInstantLine({ ...window, glassType: 'Non-Tempered' }, null, pricing).totalPkr, 6000);
});
