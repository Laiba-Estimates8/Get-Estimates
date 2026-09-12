import test from 'node:test';
import assert from 'node:assert/strict';
import { createGaugeCalculatorDefaults } from '../data/gaugeCalculatorDefaults.js';
import { deleteGaugeSettingsRow, restoreGaugeSettingsRow } from './gaugeSettingsDeletion.js';
import { validateGaugeConfig } from './gaugeCalculator.js';
test('material deletion respects both explicit and legacy gauge links', () => {
  const config = createGaugeCalculatorDefaults();
  assert.throws(() => deleteGaugeSettingsRow(config, 'materials', 'mild-steel'), /4 gauges/);
  for (const gauge of config.gauges) delete gauge.materialId;
  assert.throws(() => deleteGaugeSettingsRow(config, 'materials', 'mild-steel'), /4 gauges/);
});

test('deleting a category requires removing its products and dedicated gauges first', () => {
  let config = createGaugeCalculatorDefaults();
  assert.throws(() => deleteGaugeSettingsRow(config, 'categories', 'wrought-iron'), /product types.*gauges/);
  config = deleteGaugeSettingsRow(config, 'products', 'wrought-iron-product').draft;
  config = deleteGaugeSettingsRow(config, 'gauges', 'wrought-iron-2-sutar').draft;
  config = deleteGaugeSettingsRow(config, 'gauges', 'wrought-iron-4-sutar').draft;
  config = deleteGaugeSettingsRow(config, 'categories', 'wrought-iron').draft;
  validateGaugeConfig(config);
});
test('referenced materials, gauges and products cannot be deleted, including inactive links', () => {
  const config = createGaugeCalculatorDefaults();
  assert.throws(() => deleteGaugeSettingsRow(config, 'materials', 'wrought-iron'), /categories/);
  config.rateOverrides.push({ id: 'rate', productId: 'main-gate', gaugeId: 'gauge-16', materialId: 'mild-steel', status: 'inactive', ratePerKg: 300 });
  for (const [section, id] of [['materials', 'mild-steel'], ['gauges', 'gauge-16'], ['products', 'main-gate']]) assert.throws(() => deleteGaugeSettingsRow(config, section, id), /rate overrides/);
  const cleared = deleteGaugeSettingsRow(config, 'rateOverrides', 'rate').draft;
  assert.equal(deleteGaugeSettingsRow(cleared, 'gauges', 'gauge-16').draft.gauges.length, 5);
});
test('undo restores only the deleted row and preserves edits made after deletion', () => {
  const config = createGaugeCalculatorDefaults();
  const result = deleteGaugeSettingsRow(config, 'gauges', 'gauge-16');
  assert.equal(config.gauges.length, 6);
  result.draft.materials[0] = { ...result.draft.materials[0], ratePerKg: 325 };
  const restored = restoreGaugeSettingsRow(result.draft, result.removed);
  assert.equal(restored.gauges[0].id, 'gauge-16');
  assert.equal(restored.materials[0].ratePerKg, 325);
  assert.throws(() => restoreGaugeSettingsRow(restored, result.removed), /already been restored/);
});
test('empty added rows can be deleted without validating the incomplete draft', () => {
  const config = createGaugeCalculatorDefaults();
  config.gauges.push({ id: 'empty', name: '', thicknessMm: '', weightPerFoot: '' });
  validateGaugeConfig(deleteGaugeSettingsRow(config, 'gauges', 'empty').draft);
  assert.throws(() => deleteGaugeSettingsRow(config, 'invalid', 'empty'), /Unknown/);
});
