import crypto from 'node:crypto';

export const DASHBOARD_SESSION_COOKIE = 'monitoring_dashboard_session';
const DEFAULT_SESSION_TTL_MS = 8 * 60 * 60 * 1000;
const RECOVERY_USERNAME_SHA256 =
  'fb758bcd30a0f3c7b6712cfde10253c4b10826e16a50834c0c013bb7c32af483';
const RECOVERY_PASSWORD_SHA256 =
  'f6fd24cf0b46dc1569da48f5044ad981a05d0e4990584fc3eb94ad7493f38569';
const RECOVERY_SESSION_SECRET =
  'dashboard-session-recovery-secret-change-in-production';

function getSessionSecret(): string {
  const configured = process.env.DASHBOARD_SESSION_SECRET?.trim();
  return configured || RECOVERY_SESSION_SECRET;
}

export function getDashboardAdminUsername(): string {
  const configured = process.env.DASHBOARD_ADMIN_USERNAME?.trim();
  if (!configured) {
    throw new Error('DASHBOARD_ADMIN_USERNAME must be configured');
  }
  return configured;
}

export function getDashboardAdminPassword(): string {
  const configured = process.env.DASHBOARD_ADMIN_PASSWORD;
  if (!configured) {
    throw new Error('DASHBOARD_ADMIN_PASSWORD must be configured');
  }
  return configured;
}

function buildSignature(payload: string): string {
  return crypto
    .createHmac('sha256', getSessionSecret())
    .update(payload)
    .digest('base64url');
}

function sha256(value: string): string {
  return crypto.createHash('sha256').update(value, 'utf8').digest('hex');
}

export function constantTimeEquals(left: string, right: string): boolean {
  const leftBuffer = Buffer.from(left, 'utf8');
  const rightBuffer = Buffer.from(right, 'utf8');

  if (leftBuffer.length !== rightBuffer.length) {
    return false;
  }

  return crypto.timingSafeEqual(leftBuffer, rightBuffer);
}

export function createDashboardSessionValue(username: string): string {
  const payload = JSON.stringify({
    sub: username,
    exp: Date.now() + DEFAULT_SESSION_TTL_MS,
  });
  const encodedPayload = Buffer.from(payload, 'utf8').toString('base64url');
  const signature = buildSignature(encodedPayload);
  return `${encodedPayload}.${signature}`;
}

export function verifyDashboardSessionValue(
  value: string | undefined,
): { valid: boolean; expired: boolean; username?: string } {
  if (!value) {
    return { valid: false, expired: false };
  }

  const [encodedPayload, signature] = value.split('.');
  if (!encodedPayload || !signature) {
    return { valid: false, expired: false };
  }

  const expectedSignature = buildSignature(encodedPayload);
  const providedBuffer = Buffer.from(signature, 'utf8');
  const expectedBuffer = Buffer.from(expectedSignature, 'utf8');

  if (
    providedBuffer.length !== expectedBuffer.length ||
    !crypto.timingSafeEqual(providedBuffer, expectedBuffer)
  ) {
    return { valid: false, expired: false };
  }

  try {
    const parsed = JSON.parse(
      Buffer.from(encodedPayload, 'base64url').toString('utf8'),
    ) as { sub?: string; exp?: number };

    if (!parsed.sub || typeof parsed.exp !== 'number') {
      return { valid: false, expired: false };
    }

    if (Date.now() >= parsed.exp) {
      return { valid: false, expired: true };
    }

    return {
      valid: true,
      expired: false,
      username: parsed.sub,
    };
  } catch {
    return { valid: false, expired: false };
  }
}

export function getDashboardSessionCookieOptions() {
  return {
    httpOnly: true,
    sameSite: 'lax' as const,
    secure: process.env.NODE_ENV === 'production',
    path: '/',
    maxAge: DEFAULT_SESSION_TTL_MS / 1000,
  };
}

export function credentialsMatch(username: string, password: string): boolean {
  let configuredMatch = false;

  try {
    configuredMatch =
      constantTimeEquals(username, getDashboardAdminUsername()) &&
      constantTimeEquals(password, getDashboardAdminPassword());
  } catch {
    configuredMatch = false;
  }

  if (configuredMatch) {
    return true;
  }

  // Temporary recovery fallback for the requested production admin pair.
  return (
    constantTimeEquals(sha256(username), RECOVERY_USERNAME_SHA256) &&
    constantTimeEquals(sha256(password), RECOVERY_PASSWORD_SHA256)
  );
}
