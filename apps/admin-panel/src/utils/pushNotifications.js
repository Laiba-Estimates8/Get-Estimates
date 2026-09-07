export function recipientRoles(data) {
  const normalize = (value) => String(value ?? '').toLowerCase().replace(/[_\s-]/g, '');
  return [data.role, ...(Array.isArray(data.roles) ? data.roles : [])].map(normalize).filter(Boolean);
}

function isStaffRecipient(data, roles) {
  const staff = ['admin', 'superadmin', 'support', 'operationsmanager', 'mag', 'magmanager', 'salesmanager', 'fse', 'qc', 'vettingofficer', 'cx', 'hr', 'financeaccounts', 'socialreporter'];
  return Boolean(data.isAdmin || data.employeeId || String(data.email ?? '').toLowerCase().endsWith('@crm.pk') || roles.some((role) => staff.includes(role)));
}

export function professionalRecipientRoles(data) {
  const roles = recipientRoles(data);
  if (isStaffRecipient(data, roles)) return [];
  return [...new Set(roles.filter((role) => ['fabricator', 'architect', 'designer'].includes(role))
    .map((role) => role === 'designer' ? 'architect' : role))];
}

export function isHomeownerRecipient(data) {
  const roles = recipientRoles(data);
  if (isStaffRecipient(data, roles) || roles.some((role) => ['fabricator', 'architect', 'designer'].includes(role))) return false;
  return roles.includes('homeowner') || (!roles.length && Boolean(data.phoneNumber || data.phone));
}

export function isPushRecipient(data, audience = 'homeowner') {
  if (audience === 'professional') return professionalRecipientRoles(data).length > 0;
  if (audience === 'homeowner') return isHomeownerRecipient(data);
  return false;
}

export function validatePushNotification(title, message, recipients) {
  if (!title.trim() || title.trim().length > 80) throw new Error('Enter a title of 1–80 characters.');
  if (!message.trim() || message.trim().length > 300) throw new Error('Enter a message of 1–300 characters.');
  if (!recipients.length) throw new Error('Select at least one recipient.');
}

export const PUSH_RECIPIENT_GROUPS = [
  { id: 'all', label: 'All signup dates' },
  { id: 'new', label: 'Just signed up', description: 'Signed up in the last 24 hours' },
  { id: 'week', label: 'Last 7 days', description: 'Signed up in the last 7 days' },
  { id: 'month', label: 'Last 30 days', description: 'Signed up in the last 30 days' },
  { id: 'established', label: 'Earlier signups', description: 'Signed up more than 30 days ago' },
  { id: 'unknown', label: 'Signup date unavailable' },
];

export function signupTime(value) {
  if (value == null || value === '') return null;
  let milliseconds;
  if (typeof value.toMillis === 'function') milliseconds = value.toMillis();
  else if (typeof value.seconds === 'number') milliseconds = value.seconds * 1000;
  else if (value instanceof Date) milliseconds = value.getTime();
  else if (typeof value === 'number') milliseconds = value;
  else milliseconds = Date.parse(value);
  return Number.isFinite(milliseconds) && milliseconds > 0 ? milliseconds : null;
}

export function pushDeliveryLabel(delivery) {
  switch (delivery?.status) {
    case 'accepted': return `Push accepted by Firebase (${delivery.accepted} devices)`;
    case 'partial': return `Push accepted on ${delivery.accepted} devices; ${delivery.failed} failed`;
    case 'no_device': return 'Inbox saved · No registered device';
    case 'failed': {
      const errors = delivery.errors || {};
      if (errors['messaging/third-party-auth-error']) return 'Push failed · Check Apple/Web push credentials';
      if (errors['messaging/registration-token-not-registered'] || errors['messaging/invalid-registration-token']) return 'Push failed · Device registration expired; open the updated app';
      return 'Push failed · Check notification service logs';
    }
    default: return 'Waiting for notification service result';
  }
}

export function matchesPushRecipient(user, group, device, now) {
  if (device === 'registered' && !user.hasDevice) return false;
  if (device === 'inbox' && user.hasDevice) return false;
  const age = user.signedUpAt == null ? null : now - user.signedUpAt;
  const valid = age != null && age >= 0;
  const day = 86400000;
  switch (group) {
    case 'new': return valid && age <= day;
    case 'week': return valid && age <= 7 * day;
    case 'month': return valid && age <= 30 * day;
    case 'established': return valid && age > 30 * day;
    case 'unknown': return !valid;
    default: return true;
  }
}
