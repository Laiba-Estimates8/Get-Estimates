import test from 'node:test';
import assert from 'node:assert/strict';
import { successfulWithdrawalIds } from './catalogLifecycle.js';
test('only successful withdrawal IDs are removed after a partial batch failure', () => {
  assert.deepEqual(successfulWithdrawalIds([{status:'fulfilled',value:'removed'}, {status:'rejected',reason:new Error('failed')}, {status:'fulfilled',value:undefined}, {status:'fulfilled',value:''}]), ['removed']);
  assert.deepEqual(successfulWithdrawalIds([]), []);
});
