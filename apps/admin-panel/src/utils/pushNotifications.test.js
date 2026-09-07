import test from 'node:test';
import assert from 'node:assert/strict';
import { isHomeownerRecipient, pushDeliveryLabel, validatePushNotification } from './pushNotifications.js';

test('push reporting distinguishes inbox-only, pending, acceptance and failures', () => {
  assert.match(pushDeliveryLabel({ status: 'no_device' }), /No registered device/);
  assert.match(pushDeliveryLabel(undefined), /Waiting/);
  assert.match(pushDeliveryLabel({ status: 'accepted', accepted: 2 }), /accepted by Firebase/);
  assert.match(pushDeliveryLabel({ status: 'failed', errors: { 'messaging/third-party-auth-error': 1 } }), /credentials/);
  assert.match(pushDeliveryLabel({ status: 'failed', errors: { 'messaging/registration-token-not-registered': 1 } }), /expired/);
});

test('homeowner audience includes canonical and legacy phone profiles', () => {
  assert.equal(isHomeownerRecipient({ role: 'homeOwner' }), true);
  assert.equal(isHomeownerRecipient({ roles: ['home_owner'] }), true);
  assert.equal(isHomeownerRecipient({ phoneNumber: '+923001234567' }), true);
  assert.equal(isHomeownerRecipient({}), false);
});
test('staff and other apps are excluded even with a homeowner role', () => {
  for (const profile of [{ role: 'homeowner', roles: ['admin'] }, { role: 'architect' }, { role: 'homeowner', isAdmin: true }, { role: 'homeowner', employeeId: '123' }, { phone: '123', email: 'staff@crm.pk' }]) assert.equal(isHomeownerRecipient(profile), false);
});
test('notification requires bounded copy and recipients', () => {
  for (const args of [[' ', 'body', ['uid']], ['title', ' ', ['uid']], ['a'.repeat(81), 'body', ['uid']], ['title', 'a'.repeat(301), ['uid']], ['title', 'body', []]]) assert.throws(() => validatePushNotification(...args));
  assert.doesNotThrow(() => validatePushNotification('Title', 'Message', ['uid']));
});

import { matchesPushRecipient, signupTime } from './pushNotifications.js';
import { isPushRecipient, professionalRecipientRoles } from './pushNotifications.js';

test('professional audience supports both app roles and deduplicates designer aliases', () => {
  for (const role of ['fabricator', 'Architect', 'designer']) {
    assert.equal(isPushRecipient({ role }, 'professional'), true);
    assert.equal(isHomeownerRecipient({ role, phone: '123' }), false);
  }
  assert.deepEqual(professionalRecipientRoles({ roles: ['architect', 'designer', 'fabricator'] }), ['architect', 'fabricator']);
  assert.equal(isPushRecipient({ role: 'homeowner' }, 'professional'), false);
  assert.equal(isPushRecipient({ phone: '123' }, 'professional'), false);
  assert.equal(isPushRecipient({ role: 'fabricator' }, 'unknown'), false);
});

test('professional sends exclude staff even when their roles contain a trade', () => {
  for (const profile of [{ role: 'fabricator', isAdmin: true }, { roles: ['architect', 'admin'] }, { role: 'designer', employeeId: 'staff' }, { role: 'fabricator', email: 'STAFF@CRM.PK' }]) {
    assert.equal(isPushRecipient(profile, 'professional'), false);
  }
  assert.equal(isPushRecipient({ roles: ['homeowner', 'fabricator'] }, 'professional'), true);
});

test('signup dates support Firestore and legacy formats without inventing missing dates', () => {
  const time = Date.parse('2026-09-07T00:00:00Z');
  for (const value of [{ toMillis: () => time }, { seconds: time / 1000 }, new Date(time), time, '2026-09-07T00:00:00Z']) assert.equal(signupTime(value), time);
  for (const value of [undefined, null, '', 'not a date', 0]) assert.equal(signupTime(value), null);
});

test('signup segments handle boundaries, future dates and missing timestamps', () => {
  const now = Date.parse('2026-09-07T12:00:00Z');
  const day = 86400000;
  const match = (age, group) => matchesPushRecipient({ signedUpAt: now - age, hasDevice: true }, group, 'all', now);
  assert.equal(match(day, 'new'), true);
  assert.equal(match(day + 1, 'new'), false);
  assert.equal(match(7 * day, 'week'), true);
  assert.equal(match(7 * day + 1, 'week'), false);
  assert.equal(match(30 * day, 'month'), true);
  assert.equal(match(30 * day, 'established'), false);
  assert.equal(match(30 * day + 1, 'established'), true);
  assert.equal(match(-1, 'new'), false);
  assert.equal(match(-1, 'unknown'), true);
  assert.equal(matchesPushRecipient({ signedUpAt: null }, 'unknown', 'all', now), true);
  assert.equal(matchesPushRecipient({ signedUpAt: null }, 'new', 'all', now), false);
});

test('delivery and signup filters combine', () => {
  const now = Date.now();
  const user = { signedUpAt: now, hasDevice: false };
  assert.equal(matchesPushRecipient(user, 'new', 'inbox', now), true);
  assert.equal(matchesPushRecipient(user, 'new', 'registered', now), false);
  assert.equal(matchesPushRecipient({ ...user, hasDevice: true }, 'new', 'registered', now), true);
});
