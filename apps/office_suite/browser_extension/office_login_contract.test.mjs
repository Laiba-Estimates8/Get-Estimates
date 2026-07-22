import test from 'node:test';
import assert from 'node:assert/strict';
import {
  officeLoginEmailCandidates,
  officeRolesFromUserDoc,
  validateOfficeUserDoc,
} from './office_login_contract.mjs';

test('uses the same local-part candidates as the Flutter office login', () => {
  assert.deepEqual(officeLoginEmailCandidates('Jane'), [
    'jane@getestimates.pk',
    'jane@getstimates.pk',
    'jane@getestimate.pk',
  ]);
});

test('maps legacy employee IDs to the CRM auth address', () => {
  assert.deepEqual(officeLoginEmailCandidates('FSE202602210001'), [
    'fse202602210001@crm.pk',
  ]);
});

test('requires an active Office Suite profile', () => {
  assert.equal(validateOfficeUserDoc({ role: 'FSE', isActive: true }).role, 'FSE');
  assert.throws(
    () => validateOfficeUserDoc({ role: 'fse', isActive: false }),
    /deactivated/,
  );
  assert.throws(
    () => validateOfficeUserDoc({ role: 'homeowner', isActive: true }),
    /does not have access/,
  );
});

test('detects missing roles before approved profile recovery', () => {
  assert.deepEqual(officeRolesFromUserDoc({ fullName: 'Laiba Akram' }), []);
  assert.deepEqual(
    officeRolesFromUserDoc({ role: 'FSE', roles: ['fse'] }),
    ['fse'],
  );
});
