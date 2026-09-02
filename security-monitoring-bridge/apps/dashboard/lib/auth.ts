import crypto from 'node:crypto';

export const DASHBOARD_SESSION_COOKIE = 'monitoring_dashboard_session';
const DEFAULT_SESSION_TTL_MS = 8 * 60 * 60 * 1000;

function getRequiredEnv(name: string): string {
  const configured = process.env[name]?.trim();
  if (!configured) {
    throw new Error(`${name} must be configured`);
  }
  return configured;
}

function getSessionSecret(): string {
  const secret = getRequiredEnv('DASHBOARD_SESSION_SECRET');
  if (process.env.NODE_ENV === 'production' && secret.length < 32) {
    throw new Error('DASHBOARD_SESSION_SECRET must contain at least 32 characters');
  }
  return secret;
}

function getVerificationSecrets(): string[] {
  const previous = process.env.DASHBOARD_SESSION_SECRET_PREVIOUS?.trim();
  if (process.env.NODE_ENV === 'production' && previous && previous.length < 32) {
    throw new Error(
      'DASHBOARD_SESSION_SECRET_PREVIOUS must contain at least 32 characters',
    );
  }
  return previous ? [getSessionSecret(), previous] : [getSessionSecret()];
}

export function getDashboardAdminUsername(): string {
  return getRequiredEnv('DASHBOARD_ADMIN_USERNAME');
}

export function getDashboardAdminPassword(): string {
  const configured = process.env.DASHBOARD_ADMIN_PASSWORD?.trim();
  if (!configured) {
    throw new Error('DASHBOARD_ADMIN_PASSWORD must be configured');
  }
  if (process.env.NODE_ENV === 'production' && configured.length < 14) {
    throw new Error('DASHBOARD_ADMIN_PASSWORD must contain at least 14 characters');
  }
  return configured;
}

function buildSignature(payload: string, secret = getSessionSecret()): string {
  return crypto
    .createHmac('sha256', secret)
    .update(payload)
    .digest('base64url');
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

  const providedBuffer = Buffer.from(signature, 'utf8');
  const signatureIsValid = getVerificationSecrets().some((secret) => {
    const expectedBuffer = Buffer.from(
      buildSignature(encodedPayload, secret),
      'utf8',
    );
    return (
      providedBuffer.length === expectedBuffer.length &&
      crypto.timingSafeEqual(providedBuffer, expectedBuffer)
    );
  });

  if (!signatureIsValid) {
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
  return (
    constantTimeEquals(username, getDashboardAdminUsername()) &&
    constantTimeEquals(password, getDashboardAdminPassword())
  );
}

export function buildLoginRateLimitIdentifier(
  clientAddress: string,
  username: string,
): string {
  return crypto
    .createHmac('sha256', getSessionSecret())
    .update(`${clientAddress.trim().toLowerCase()}|${username.trim().toLowerCase()}`)
    .digest('hex')
    .slice(0, 32);
}
