// One-time editable seed data. Calculations only consume persisted master data.
export function createGaugeCalculatorDefaults() {
  const categories = ['Gates', 'Doors', 'Windows', 'Railings', 'Grills', 'Other'].map((name) => ({ id: name.toLowerCase(), name, status: 'active' }));
  const types = { gates: ['Main Gate', 'Sliding Gate', 'Double Gate', 'Custom Gate'], doors: ['Entrance Door', 'Room Door', 'Custom Door'], windows: ['Fixed Window', 'Sliding Window', 'Custom Window'], railings: ['Stair Railing', 'Balcony Railing'], grills: ['Safety Grill', 'Window Grill'], other: ['Custom Product'] };
  return addWroughtIronConfig({ schemaVersion: 1, calculationBasis: 'running_ft', revision: 0, categories,
    products: Object.entries(types).flatMap(([categoryId, names]) => names.map((name) => ({ id: name.toLowerCase().replaceAll(' ', '-'), categoryId, name, description: '', status: 'active' }))),
    gauges: [[16, 1.5, 1.125], [14, 2, 1.5], [12, 2.5, 1.875], [10, 3, 2.25]].map(([gauge, thicknessMm, weightPerFoot]) => ({ id: `gauge-${gauge}`, name: `${gauge} Gauge`, materialId: 'mild-steel', thicknessMm, weightPerFoot, status: 'active' })),
    materials: [{ id: 'mild-steel', name: 'Mild steel', ratePerKg: 300, currency: 'PKR', status: 'active' }],
    rateOverrides: [],
  });
}

export function addWroughtIronConfig(config) {
  const next = structuredClone(config);
  const key = (name) => String(name).toLowerCase().replace(/[\s_-]/g, '');
  let category = next.categories.find((c) => key(c.name) === 'wroughtiron');
  if (!category) {
    category = { id: 'wrought-iron', name: 'Wrought Iron', status: 'active' };
    next.categories.push(category);
  }
  let material = next.materials.find((m) => key(m.name) === 'wroughtiron');
  if (!material) {
    material = { id: 'wrought-iron', name: 'Wrought Iron', ratePerKg: 400, currency: 'PKR', status: 'active' };
    next.materials.push(material);
  }
  category.materialId = material.id;
  if (!next.products.some((p) => p.categoryId === category.id)) next.products.push({ id: 'wrought-iron-product', categoryId: category.id, name: 'Wrought Iron Product', description: '', status: 'active' });
  for (const [sutar, thicknessMm] of [[2, 6], [4, 12]]) {
    const matches = next.gauges.filter((g) => (!g.categoryId || g.categoryId === category.id) && key(g.name) === `${sutar}sutar`);
    const existing = matches.find((g) => Number(g.weightPerFoot) > 0) || matches[0];
    if (existing) {
      existing.categoryId = category.id;
      existing.materialId = material.id;
      existing.thicknessMm = thicknessMm;
      if (existing.weightPerFoot === '' || existing.weightPerFoot === undefined) existing.weightPerFoot = null;
      next.gauges = next.gauges.filter((g) => g === existing || !matches.includes(g) || Number(g.weightPerFoot) > 0);
    }
    else next.gauges.push({ id: `wrought-iron-${sutar}-sutar`, categoryId: category.id, materialId: material.id, name: `${sutar} Sutar`, thicknessMm, weightPerFoot: null, status: 'active' });
  }
  return next;
}
