import test from 'node:test';
import assert from 'node:assert/strict';
import { customerEstimateDocumentId, customerEstimateSnapshot } from './customerEstimate.js';

test('publication matches homeowner discovery and keeps the exact snapshot', () => {
  const input = { id: 'estimate-1', customer: { id: 'owner-1', name: 'Customer' }, title: 'My estimate', notes: 'Site measurements required', items: [{ title: 'Gate', quantity: 2, totalPkr: 12345 }], totalPkr: 12345 };
  const result = customerEstimateSnapshot(input);
  assert.equal(result.userId, 'owner-1');
  assert.equal(result.designId, 'admin-estimate-estimate-1');
  assert.equal(result.total, 12345);
  assert.deepEqual(result.items, input.items);
  input.items[0].totalPkr = 1;
  assert.equal(result.items[0].totalPkr, 12345);
  assert.equal(customerEstimateDocumentId('estimate-1', 'owner-1'), 'owner-1_admin-estimate-estimate-1');
});
test('walk-in estimates cannot be published without a homeowner identity', () => {
  assert.throws(() => customerEstimateSnapshot({ id: 'estimate', customer: { name: 'Walk in' } }), /registered homeowner/);
});
