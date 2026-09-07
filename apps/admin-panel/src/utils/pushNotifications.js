export function isHomeownerRecipient(data) {
  const normalize = (value) => String(value ?? '').toLowerCase().replace(/[_\s-]/g, '');
  const roles = [data.role, ...(Array.isArray(data.roles) ? data.roles : [])].map(normalize).filter(Boolean);
  const excluded = ['admin', 'superadmin', 'support', 'fabricator', 'architect', 'operationsmanager', 'mag', 'magmanager', 'salesmanager', 'fse', 'qc', 'vettingofficer', 'cx', 'hr', 'financeaccounts', 'socialreporter'];
  if (data.isAdmin || data.employeeId || String(data.email ?? '').endsWith('@crm.pk') || roles.some((role) => excluded.includes(role))) return false;
  return roles.includes('homeowner') || (!roles.length && Boolean(data.phoneNumber || data.phone));
}

export function validatePushNotification(title, message, recipients) {
  if (!title.trim() || title.trim().length > 80) throw new Error('Enter a title of 1–80 characters.');
  if (!message.trim() || message.trim().length > 300) throw new Error('Enter a message of 1–300 characters.');
  if (!recipients.length) throw new Error('Select at least one homeowner.');
}

export const PUSH_RECIPIENT_GROUPS = [
  { id: 'all', label: 'All homeowners' },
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
