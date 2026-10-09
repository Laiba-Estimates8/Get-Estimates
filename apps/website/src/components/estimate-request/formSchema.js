const choice = (key, label, options) => ({ key, label, options: [...options, 'Please advise'], required: true });
const text = (key, label, required = false) => ({ key, label, required });
const rooms = ['Kitchen', 'Living Room', 'Bedroom', 'Home Office', 'Bathroom', 'Dining Room', 'Study Room', 'Restaurant', 'Gaming Room', 'Office', 'Attic', 'Toilet', 'Other'];
const material = text('material', 'Preferred material (or “please advise”)');
const finish = text('finish', 'Preferred finish / colour');
const door = [choice('leaf', 'Door leaves', ['Single', 'Double']), material, text('frame', 'Frame requirements'), finish];

export const categories = [
  { id: 'main-gates', name: 'Main Gates', dimensions: ['Opening width', 'Opening height'], fields: [choice('pillars', 'MS pillars', ['With MS pillars', 'Without MS pillars']), choice('opening', 'Opening style', ['Sliding', 'Swing']), choice('operation', 'Operation', ['Manual', 'Automatic']), material, finish] },
  { id: 'entrance-doors', name: 'Entrance Doors', dimensions: ['Opening width', 'Opening height'], fields: door },
  { id: 'room-doors', name: 'Room Doors', dimensions: ['Opening width', 'Opening height'], fields: door },
  { id: 'windows', name: 'Windows', dimensions: ['Opening width', 'Opening height'], fields: [choice('opening', 'Window type', ['Sliding', 'Open hinged', 'Fixed']), choice('material', 'Frame material', ['Aluminium', 'UPVC']), choice('glazing', 'Glazing', ['Single', 'Double']), choice('mesh', 'Insect mesh', ['Yes', 'No']), text('glass', 'Glass type / thickness, if known'), finish] },
  { id: 'railings', name: 'Railings', dimensions: ['Total railing length', 'Railing height'], fields: [choice('location', 'Installation location', ['Staircase', 'Balcony', 'Terrace', 'Other']), material, finish] },
  { id: 'safety-grills', name: 'Safety Grills', dimensions: ['Width', 'Height'], fields: [text('location', 'Installation location', true), material, finish] },
  { id: 'kitchen-cabinets', name: 'Kitchen Cabinets', dimensions: ['Cabinet run length', 'Height', 'Depth'], fields: [choice('layout', 'Kitchen layout', ['Straight', 'L-shaped', 'U-shaped', 'Parallel', 'Island']), text('cabinetType', 'Base / wall / tall cabinets'), material, text('countertop', 'Countertop requirements'), text('accessories', 'Storage and accessories'), finish] },
  { id: 'clothing-wardrobe', name: 'Clothing Wardrobe', dimensions: ['Width', 'Height', 'Depth'], fields: [choice('opening', 'Door style', ['Hinged', 'Sliding']), text('interior', 'Shelves, drawers and hanging space'), material, finish] },
  { id: 'wardrobe-panels', name: 'Wardrobe Panels', dimensions: ['Panel width', 'Panel height'], fields: [material, finish] },
  { id: 'space-designer', name: 'Space Designer', dimensions: ['Room length', 'Room width'], fields: [choice('room', 'Room type', rooms), text('style', 'Preferred style'), text('work', 'Work required / changes you want', true)] },
  { id: 'ceilings', name: 'Ceilings', dimensions: ['Room length', 'Room width'], fields: [choice('room', 'Room type', rooms), material, text('style', 'Ceiling style'), text('lighting', 'Lighting requirements')] },
  { id: 'architecture', name: 'Architecture', dimensions: ['Plot length', 'Plot width'], fields: [text('plotSize', 'Plot size / area and unit', true), text('floors', 'Number of floors', true), text('bedrooms', 'Bedrooms required', true), text('bathrooms', 'Bathrooms required', true), text('drawings', 'Required drawings / house map', true), choice('existingPlan', 'Existing plan available?', ['Yes', 'No'])] },
];
export const units = ['ft', 'in', 'cm', 'm'];
export const newItem = () => ({ label: '', values: ['', '', ''], unit: 'ft', quantity: '1', unknown: false });
export function normalizePhone(value) {
  let phone = value.replace(/[\s()+-]/g, '');
  if (/^03\d{9}$/.test(phone)) phone = `92${phone.slice(1)}`;
  return /^[1-9]\d{9,14}$/.test(phone) ? phone : '';
}
export function validateRequest(category, contact, details, items) {
  if (!category) return 'Please choose a category.';
  if (contact.name.trim().length < 2) return 'Please enter your name.';
  if (!normalizePhone(contact.phone)) return 'Enter a valid WhatsApp number, such as 03xxxxxxxxx or +923xxxxxxxxx.';
  if (!contact.city.trim() || !contact.area.trim() || !contact.stage) return 'Please enter your city, area and project stage.';
  if (!contact.consent) return 'Please allow Support to contact you about this request.';
  for (const field of category.fields) {
    if (field.required && !details[field.key]?.trim()) return `Please complete: ${field.label}.`;
    if (field.options && details[field.key] && !field.options.includes(details[field.key])) return `Choose a valid option for ${field.label}.`;
  }
  if (!items.length || items.length > 10) return 'Add between 1 and 10 measurement items.';
  for (const item of items) {
    if (!Number.isInteger(Number(item.quantity)) || Number(item.quantity) < 1 || Number(item.quantity) > 100) return 'Quantity must be a whole number from 1 to 100.';
    if (!units.includes(item.unit)) return 'Choose a measurement unit.';
    if (!item.unknown && category.dimensions.some((_, i) => !item.values[i]?.trim() || !Number.isFinite(Number(item.values[i])) || Number(item.values[i]) <= 0)) return 'Enter positive measurements, or select “Measurement help needed”.';
  }
  return '';
}
export function requestSummary(category, contact, details, items) {
  return [
    ['Category', category.name], ['Name', contact.name.trim()], ['WhatsApp', normalizePhone(contact.phone)], ['City', contact.city.trim()], ['Area / society', contact.area.trim()], ['Project stage', contact.stage],
    ...items.map((item, i) => [`Item ${i + 1}${item.label ? ` — ${item.label}` : ''}`, `${item.unknown ? 'Measurement help needed' : category.dimensions.map((label, j) => `${label}: ${item.values[j]} ${item.unit}`).join(' × ')}; quantity: ${item.quantity}`]),
    ...category.fields.map(field => [field.label, details[field.key] || 'Please advise']),
    ['Preferred completion time', contact.time || 'Not specified'], ['Design / additional notes', contact.notes || 'None'],
  ];
}
