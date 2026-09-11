import { gaugeMaterialId } from './gaugeCalculator.js';

const LINKS = {
  categories: [['products', 'categoryId', 'product types'], ['gauges', 'categoryId', 'gauges']],
  products: [['rateOverrides', 'productId', 'rate overrides']],
  gauges: [['rateOverrides', 'gaugeId', 'rate overrides']],
  materials: [['categories', 'materialId', 'categories'], ['gauges', 'materialId', 'gauges'], ['rateOverrides', 'materialId', 'rate overrides']],
  rateOverrides: [],
};

export function deleteGaugeSettingsRow(config, section, id) {
  if (!Object.hasOwn(LINKS, section)) throw new Error('Unknown settings section.');
  const index = config[section].findIndex((row) => row.id === id);
  if (index < 0) throw new Error('This row has already been removed.');
  const dependencies = LINKS[section].flatMap(([key, field, label]) => {
    const count = config[key].filter((row) => (key === 'gauges' && field === 'materialId' ? gaugeMaterialId(config, row) : row[field]) === id).length;
    return count ? [`${count} ${label}`] : [];
  });
  if (dependencies.length) throw new Error(`Cannot delete: used by ${dependencies.join(' and ')}. Delete or reassign those rows first, or set this row to Inactive.`);
  return {
    draft: { ...config, [section]: config[section].filter((row) => row.id !== id) },
    removed: { section, index, row: config[section][index] },
  };
}

export function restoreGaugeSettingsRow(config, removed) {
  if (config[removed.section].some((row) => row.id === removed.row.id)) throw new Error('This row has already been restored.');
  const rows = [...config[removed.section]];
  rows.splice(Math.min(removed.index, rows.length), 0, removed.row);
  return { ...config, [removed.section]: rows };
}
