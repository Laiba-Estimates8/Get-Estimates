import { test } from 'node:test';
import assert from 'node:assert/strict';
import { categories, newItem, normalizePhone, requestSummary, validateRequest } from './formSchema.js';
import { saveEstimateRequest } from '../../lib/estimateRequestApi.js';

const contact = { name: 'Sample Customer', phone: '03199360204', city: 'Test City', area: 'Test Area', stage: 'New installation / build', consent: true };
const complete = category => Object.fromEntries(category.fields.map(field => [field.key, field.options?.[0] || 'Sample requirement']));
test('all 12 category links resolve to distinct valid schemas and summaries', () => {
  assert.equal(categories.length, 12); assert.equal(new Set(categories.map(c => c.id)).size, 12);
  for (const category of categories) {
    const details = complete(category);
    const items = [{ ...newItem(), values: ['12', '7', '2'] }];
    assert.equal(validateRequest(category, contact, details, items), '');
    const rows = requestSummary(category, contact, details, items);
    assert.equal(rows[0][1], category.name);
    assert.ok(rows.some(([label]) => label.startsWith('Item 1')));
  }
});
test('rejects bad contact, missing dimensions, invalid quantity and unapproved contact', () => {
  const category = categories[0], details = complete(category), items = [newItem()];
  assert.match(validateRequest(category, contact, details, items), /measurements/);
  items[0].unknown = true;
  assert.equal(validateRequest(category, contact, details, items), '');
  assert.match(validateRequest(category, { ...contact, phone: '123' }, details, items), /WhatsApp/);
  assert.match(validateRequest(category, { ...contact, consent: false }, details, items), /allow Support/);
  items[0].quantity = '1.5';
  assert.match(validateRequest(category, contact, details, items), /whole number/);
  assert.equal(normalizePhone('+92 319 9360204'), '923199360204');
});
test('ceiling dimensions are room length and width; requests do not mix categories', () => {
  assert.deepEqual(categories.find(c => c.id === 'ceilings').dimensions, ['Room length', 'Room width']);
  assert.ok(!categories[0].fields.some(f => ['glazing', 'bedrooms'].includes(f.key)));
});
test('submission carries saved contact, full details and a stable retry identity', async () => {
  const category = categories[0], rows = requestSummary(category, contact, complete(category), [{ ...newItem(), unknown: true }]);
  const sent = [];
  const fetcher = async (_url, init) => { sent.push(JSON.parse(init.body)); return { ok: true, json: async () => ({ ok: true, threadId: 'thread', ticketId: 'ticket' }) }; };
  const input = { requestId: 'estimate_same-id', category, contact, rows };
  await saveEstimateRequest(input, fetcher); await saveEstimateRequest(input, fetcher);
  assert.equal(sent[0].sessionId, sent[1].sessionId);
  assert.equal(sent[0].handoff, true);
  assert.equal(sent[0].customerContext.fields.Category, 'Main Gates');
  assert.equal(sent[0].userProfile.whatsappNumber, '923199360204');
  assert.equal(sent[0].history.length, rows.length);
});
test('does not report success on rejection or malformed success; permits retry', async () => {
  const input = { requestId: 'estimate_test', category: categories[0], contact, rows: [['WhatsApp', '923199360204']] };
  for (const response of [{ ok: false, json: async () => ({ error: 'failed' }) }, { ok: true, json: async () => ({ ok: true }) }]) {
    await assert.rejects(saveEstimateRequest(input, async () => response), /could not be confirmed/);
  }
});
