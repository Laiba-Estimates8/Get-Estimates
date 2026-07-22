export const OFFICE_LOGIN_DOMAINS = ['getestimates.pk', 'getstimates.pk', 'getestimate.pk'];

export const OFFICE_STAFF_ROLES = new Set([
  'superadmin', 'cto', 'operationsmanager', 'admin', 'mag', 'magmanager',
  'salesmanager', 'fse', 'qc', 'vettingofficer', 'cx', 'hr',
  'financeaccounts', 'technologydevelopment',
]);

export function canonicalOfficeRole(role) {
  return String(role || '').trim().toLowerCase().replaceAll(' ', '');
}

export function looksLikeEmployeeId(value) {
  return /^[A-Za-z]{2,}\d+$/.test(String(value || '').trim());
}

export function employeeIdToEmail(employeeId) {
  return `${String(employeeId || '').trim().toLowerCase()}@crm.pk`;
}

// Keep aligned with officeLoginEmailCandidates() in the Flutter app.
export function officeLoginEmailCandidates(input) {
  const value = String(input || '').trim().toLowerCase();
  if (!value) return [];
  if (value.includes('@')) {
    const parts = value.split('@');
    if (parts.length !== 2 || !parts[0] || !parts[1]) return [];
    const [local, domain] = parts;
    const emails = [value];
    if (OFFICE_LOGIN_DOMAINS.includes(domain)) {
      for (const candidateDomain of OFFICE_LOGIN_DOMAINS) {
        const email = `${local}@${candidateDomain}`;
        if (!emails.includes(email)) emails.push(email);
      }
    }
    return emails;
  }
  if (looksLikeEmployeeId(value)) return [employeeIdToEmail(value)];
  return OFFICE_LOGIN_DOMAINS.map((domain) => `${value}@${domain}`);
}

export function officeRolesFromUserDoc(userDoc) {
  const roles = [];
  const add = (value) => {
    const role = canonicalOfficeRole(value);
    if (role && !roles.includes(role)) roles.push(role);
  };
  if (Array.isArray(userDoc?.roles)) userDoc.roles.forEach(add);
  add(userDoc?.role);
  return roles;
}

export function validateOfficeUserDoc(userDoc) {
  if (!userDoc) throw new Error('Office Suite profile not found. Ask HR to confirm your account.');
  if (userDoc.isActive === false) {
    throw new Error('This account has been deactivated. Contact your admin.');
  }
  if (!officeRolesFromUserDoc(userDoc).some((role) => OFFICE_STAFF_ROLES.has(role))) {
    throw new Error('This account does not have access to Office Suite.');
  }
  return userDoc;
}

export function officeAuthErrorMessage(code) {
  switch (String(code || '').toUpperCase()) {
    case 'EMAIL_NOT_FOUND':
      return 'No account for this work email. Ask HR to confirm you were added to Office Suite.';
    case 'USER_DISABLED':
      return 'This account has been deactivated. Contact your admin.';
    case 'TOO_MANY_ATTEMPTS_TRY_LATER':
      return 'Too many failed attempts. Wait about 15 minutes, then try again.';
    default:
      return 'Invalid work email or password.';
  }
}
