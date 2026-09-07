import { computeWindowsBudgetPkrFromBidData } from '../firebase/windowBidBudget.js';

export const ESTIMATE_CATEGORIES = [
  ['windows', 'Windows'], ['main_gate', 'Main Gates'], ['entrance_door', 'Entrance Doors'],
  ['room_door', 'Room Doors'], ['railings', 'Railings'], ['safety_grills', 'Safety Grills'],
  ['wardrobe_panels', 'Wardrobe Aluminum Panels'], ['ceilings', 'Ceilings'],
];
export const PILLAR_OPTIONS = [['with_ms_pillar', 'With MS Pillar'], ['without_ms_pillar', 'Without MS Pillar']];
export const money = (value) => `PKR ${Number(value || 0).toLocaleString('en-PK', { maximumFractionDigits: 0 })}`;
export function productEstimateCategory(product) {
  const text = [product.categoryId, product.category, product.subCategoryId, product.subCategory].join(' ').toLowerCase().replace(/[_-]/g, ' ');
  if (/main gate/.test(text)) return 'main_gate';
  if (/entrance door/.test(text)) return 'entrance_door';
  if (/room door/.test(text)) return 'room_door';
  if (/ceiling/.test(text)) return 'ceilings';
  if (/wardrobe|aluminum panel|aluminium panel/.test(text)) return 'wardrobe_panels';
  if (/safety grill|grill/.test(text)) return 'safety_grills';
  if (/railing/.test(text)) return 'railings';
  if (/window/.test(text)) return 'windows';
  return null;
}
export function positiveNumber(value, label, max = 100000000) {
  const n = Number(value);
  if (!Number.isFinite(n) || n <= 0 || n > max) throw new Error(`${label} must be greater than zero and at most ${max.toLocaleString()}.`);
  return n;
}
export function calculateInstantLine(input, product, pricing) {
  const width = positiveNumber(input.width, 'Width / length (ft)', 1000);
  const height = positiveNumber(input.height, 'Height / depth (ft)', 1000);
  const quantity = positiveNumber(input.quantity, 'Quantity', 100);
  if (!Number.isInteger(quantity)) throw new Error('Quantity must be a whole number.');
  if (!ESTIMATE_CATEGORIES.some(([id]) => id === input.category)) throw new Error('Choose a supported category.');
  const area = width * height;
  let unitTotal; let rate = null; let automation = 0;
  if (input.category === 'windows') {
    if (!pricing) throw new Error('Window pricing is unavailable. Load or configure material prices first.');
    unitTotal = computeWindowsBudgetPkrFromBidData(pricing, { estimatePayload: {
      materialType: input.materialType, windowEstimates: [{ width: `${width} ft`, height: `${height} ft`,
        company: input.company, material_origin: input.company, frame_width: input.frameWidth,
        window_type_id: input.operation, glazing_index: Number(input.glazing), gauge: input.gauge,
        frame_color_index: Number(input.frameColor), glass_color_index: Number(input.glassColor),
        glass_type: input.glassType, glass_thickness: input.glassThickness,
        has_mesh: Boolean(input.mesh), is_georgian_bar_enabled: Boolean(input.georgian),
      }],
    } });
    positiveNumber(unitTotal, 'Calculated window price');
  } else {
    if (!product || productEstimateCategory(product) !== input.category) throw new Error('Choose a design in this category.');
    rate = positiveNumber(input.category === 'main_gate' ? product.materialPricesByPillar?.[input.pillar] : product.materialPricePerSqft, 'Saved design rate');
    if (input.category === 'main_gate' && input.automatic) automation = positiveNumber(product.materialPricesByPillar?.automatic, 'Saved automation price');
    unitTotal = area * rate + automation;
  }
  const totalPkr = Math.round(unitTotal * quantity);
  positiveNumber(totalPkr, 'Line total');
  return { id: input.id, category: input.category, title: product?.title || `${input.materialType} ${input.operation.replace(/_/g, ' ')}`,
    productId: product?.productId || null, imageUrl: product?.imageUrl || '', width, height, quantity, area,
    rate, automation, unitTotal: Math.round(unitTotal), totalPkr, options: { ...input } };
}
export function estimateTotal(items) {
  if (!Array.isArray(items) || !items.length || items.length > 100) throw new Error('Add between 1 and 100 estimate items.');
  return items.reduce((sum, item) => sum + positiveNumber(item.totalPkr, 'Line total'), 0);
}
