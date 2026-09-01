import { cookies } from 'next/headers';
import { NextResponse } from 'next/server';
import {
  buildLoginRateLimitIdentifier,
  createDashboardSessionValue,
  credentialsMatch,
  DASHBOARD_SESSION_COOKIE,
  getDashboardSessionCookieOptions,
  verifyDashboardSessionValue,
} from '../../../../lib/auth';

export const runtime = 'nodejs';
export const dynamic = 'force-dynamic';

const DEFAULT_LOCAL_BACKEND_URL = 'http://localhost:8080';
const PROXY_TIMEOUT_MS = 10_000;
const MAX_LOGIN_BODY_BYTES = 4_096;
const MAX_PROXY_BODY_BYTES = 65_536;
const MAX_USERNAME_LENGTH = 128;
const MAX_PASSWORD_LENGTH = 512;

type RouteContext = {
  params?: { path?: string[] } | Promise<{ path?: string[] }>;
};

const DASHBOARD_ROUTE_RULES = [
  { method: 'GET', pattern: /^stats$/ },
  { method: 'GET', pattern: /^errors\/trending$/ },
  { method: 'GET', pattern: /^errors\/timeline$/ },
  { method: 'GET', pattern: /^errors\/logs$/ },
  { method: 'PATCH', pattern: /^errors\/[^/]+\/resolve$/ },
  { method: 'GET', pattern: /^connections$/ },
  { method: 'GET', pattern: /^security-program$/ },
  { method: 'PATCH', pattern: /^security-program\/[^/]+$/ },
] as const;

function getRequiredEnv(name: string): string {
  const configured = process.env[name]?.trim();
  if (!configured) {
    throw new Error(`${name} must be configured`);
  }
  return configured;
}

function getBackendBaseUrl(): string {
  const configured =
    process.env.MONITORING_BACKEND_URL?.trim() ||
    process.env.NEXT_PUBLIC_API_URL?.trim();

  if (configured) {
    const url = new URL(configured);
    if (
      process.env.NODE_ENV === 'production' &&
      (url.protocol !== 'https:' || url.username || url.password)
    ) {
      throw new Error(
        'MONITORING_BACKEND_URL must use HTTPS without embedded credentials',
      );
    }
    return url.origin;
  }

  if (process.env.NODE_ENV === 'production') {
    throw new Error('MONITORING_BACKEND_URL must be configured');
  }

  return DEFAULT_LOCAL_BACKEND_URL;
}

function getDashboardApiKey(): string {
  const key = getRequiredEnv('MONITORING_DASHBOARD_API_KEY');
  if (process.env.NODE_ENV === 'production' && key.length < 32) {
    throw new Error(
      'MONITORING_DASHBOARD_API_KEY must contain at least 32 characters',
    );
  }
  return key;
}

function buildBackendUrl(pathSegments: string[] | undefined, search: string): string {
  const backendUrl = new URL(getBackendBaseUrl());
  const dashboardPath = '/api/v1/dashboard';
  const suffix = Array.isArray(pathSegments) && pathSegments.length > 0
    ? `/${pathSegments.map((segment) => encodeURIComponent(segment)).join('/')}`
    : '';

  backendUrl.pathname = `${dashboardPath}${suffix}`;
  backendUrl.search = search;
  return backendUrl.toString();
}

async function getPathSegments(context: RouteContext): Promise<string[]> {
  const params = context.params ? await context.params : undefined;
  return Array.isArray(params?.path) ? params.path : [];
}

function isAuthRoute(pathSegments: string[]): boolean {
  return pathSegments[0] === 'auth';
}

function isTrustedMutationOrigin(request: Request): boolean {
  const method = request.method.toUpperCase();
  if (method === 'GET' || method === 'HEAD') {
    return true;
  }

  const origin = request.headers.get('origin');
  return Boolean(origin && origin === new URL(request.url).origin);
}

function isAllowedDashboardRoute(method: string, pathSegments: string[]): boolean {
  if (pathSegments.some((segment) => !segment || segment === '.' || segment === '..')) {
    return false;
  }

  const path = pathSegments.join('/');
  return DASHBOARD_ROUTE_RULES.some(
    (rule) => rule.method === method && rule.pattern.test(path),
  );
}

function getClientAddress(request: Request): string {
  const forwardedFor = request.headers.get('x-forwarded-for');
  return forwardedFor?.split(',')[0]?.trim()
    || request.headers.get('x-real-ip')?.trim()
    || 'unknown';
}

async function admitLoginAttempt(request: Request, username: string): Promise<{
  admitted: boolean;
  status: number;
  identifier: string;
}> {
  const identifier = buildLoginRateLimitIdentifier(getClientAddress(request), username);
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), PROXY_TIMEOUT_MS);

  try {
    const response = await fetch(`${getBackendBaseUrl()}/api/v1/dashboard/auth/login-attempt`, {
      method: 'POST',
      cache: 'no-store',
      headers: {
        Authorization: `Bearer ${getDashboardApiKey()}`,
        'Content-Type': 'application/json',
        'X-Device-ID': `dashboard-login-${identifier}`,
      },
      body: '{}',
      signal: controller.signal,
    });

    return {
      admitted: response.ok,
      status: response.status === 429 ? 429 : response.ok ? 204 : 503,
      identifier,
    };
  } catch {
    return { admitted: false, status: 503, identifier };
  } finally {
    clearTimeout(timeout);
  }
}

async function handleAuthRoute(
  request: Request,
  pathSegments: string[],
): Promise<Response> {
  const action = pathSegments[1] || '';

  if (request.method === 'GET' && action === 'session') {
    let session: ReturnType<typeof verifyDashboardSessionValue>;

    try {
      const sessionCookie = (await cookies()).get(DASHBOARD_SESSION_COOKIE)?.value;
      session = verifyDashboardSessionValue(sessionCookie);
    } catch (error) {
      const message =
        error instanceof Error && error.message.includes('must be configured')
          ? 'Dashboard authentication is not configured.'
          : 'Unable to check dashboard session right now.';

      return NextResponse.json(
        {
          authenticated: false,
          message,
        },
        { status: 500 },
      );
    }

    if (!session.valid) {
      return NextResponse.json(
        {
          authenticated: false,
          expired: session.expired,
        },
        { status: 401 },
      );
    }

    return NextResponse.json({
      authenticated: true,
      username: session.username,
    });
  }

  if (request.method === 'POST' && action === 'logout') {
    const response = NextResponse.json({
      authenticated: false,
    });

    response.cookies.set(DASHBOARD_SESSION_COOKIE, '', {
      ...getDashboardSessionCookieOptions(),
      maxAge: 0,
    });

    return response;
  }

  if (request.method === 'POST' && action === 'login') {
    try {
      const contentLength = Number(request.headers.get('content-length') || '0');
      if (Number.isFinite(contentLength) && contentLength > MAX_LOGIN_BODY_BYTES) {
        return NextResponse.json(
          { authenticated: false, message: 'Invalid sign-in request.' },
          { status: 413 },
        );
      }

      const body = (await request.json()) as {
        username?: string;
        password?: string;
      };

      const username = body.username?.trim() || '';
      const password = body.password || '';

      if (
        username.length === 0
        || password.length === 0
        || username.length > MAX_USERNAME_LENGTH
        || password.length > MAX_PASSWORD_LENGTH
      ) {
        return NextResponse.json(
          { authenticated: false, message: 'Invalid admin credentials.' },
          { status: 401 },
        );
      }

      const loginAttempt = await admitLoginAttempt(request, username);

      if (!loginAttempt.admitted) {
        return NextResponse.json(
          {
            authenticated: false,
            message: loginAttempt.status === 429
              ? 'Too many sign-in attempts. Try again later.'
              : 'Secure sign-in is temporarily unavailable.',
          },
          { status: loginAttempt.status },
        );
      }

      const isValid = credentialsMatch(username, password);

      if (!isValid) {
        console.warn('Dashboard login rejected', {
          identifier: loginAttempt.identifier,
        });
        return NextResponse.json(
          {
            authenticated: false,
            message: 'Invalid admin credentials.',
          },
          { status: 401 },
        );
      }

      const response = NextResponse.json({
        authenticated: true,
      });

      response.cookies.set(
        DASHBOARD_SESSION_COOKIE,
        createDashboardSessionValue(username),
        getDashboardSessionCookieOptions(),
      );

      return response;
    } catch (error) {
      const message =
        error instanceof Error && error.message.includes('must be configured')
          ? 'Dashboard authentication is not configured.'
          : 'Unable to sign in right now.';
      return NextResponse.json(
        {
          authenticated: false,
          message,
        },
        { status: 500 },
      );
    }
  }

  return NextResponse.json({ message: 'Not found' }, { status: 404 });
}

async function proxyRequest(
  request: Request,
  context: RouteContext,
): Promise<Response> {
  if (!isTrustedMutationOrigin(request)) {
    return NextResponse.json(
      { error: 'Forbidden', message: 'Request origin is not trusted.' },
      { status: 403 },
    );
  }

  const pathSegments = await getPathSegments(context);

  if (isAuthRoute(pathSegments)) {
    return handleAuthRoute(request, pathSegments);
  }

  const sessionCookie = (await cookies()).get(DASHBOARD_SESSION_COOKIE)?.value;
  const session = verifyDashboardSessionValue(sessionCookie);

  if (!session.valid) {
    return NextResponse.json(
      {
        error: 'Unauthorized',
        expired: session.expired,
        message: 'Dashboard session is missing or expired.',
      },
      { status: 401 },
    );
  }

  const method = request.method.toUpperCase();
  if (!isAllowedDashboardRoute(method, pathSegments)) {
    return NextResponse.json(
      { error: 'Not Found', message: 'Dashboard route is not allowed.' },
      { status: 404 },
    );
  }

  const targetUrl = buildBackendUrl(pathSegments, new URL(request.url).search);

  const contentLength = Number(request.headers.get('content-length') || '0');
  if (Number.isFinite(contentLength) && contentLength > MAX_PROXY_BODY_BYTES) {
    return NextResponse.json(
      { error: 'Payload Too Large', message: 'Dashboard request is too large.' },
      { status: 413 },
    );
  }

  const contentType = request.headers.get('content-type');
  const bodyText =
    method !== 'GET' && method !== 'HEAD' ? await request.text() : undefined;
  if (
    bodyText !== undefined &&
    Buffer.byteLength(bodyText, 'utf8') > MAX_PROXY_BODY_BYTES
  ) {
    return NextResponse.json(
      { error: 'Payload Too Large', message: 'Dashboard request is too large.' },
      { status: 413 },
    );
  }
  const baseInit: RequestInit = {
    method,
    cache: 'no-store',
  };

  if (bodyText !== undefined) {
    baseInit.body = bodyText;
  }

  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), PROXY_TIMEOUT_MS);

  try {
    const headers = new Headers();
    headers.set('Authorization', `Bearer ${getDashboardApiKey()}`);
    headers.set('Accept', request.headers.get('accept') || 'application/json');

    if (contentType) {
      headers.set('Content-Type', contentType);
    }

    const response = await fetch(targetUrl, {
      ...baseInit,
      headers,
      signal: controller.signal,
    });
    const body = await response.arrayBuffer();

    const responseHeaders = new Headers();
    const contentTypeResponse = response.headers.get('content-type');
    if (contentTypeResponse) {
      responseHeaders.set('Content-Type', contentTypeResponse);
    }

    return new Response(body, {
      status: response.status,
      statusText: response.statusText,
      headers: responseHeaders,
    });
  } catch (error) {
    const isConfigurationError =
      error instanceof Error && error.message.includes('must be configured');
    const isTimeout =
      error instanceof Error &&
      (error.name === 'AbortError' || error.message.includes('aborted'));

    return NextResponse.json(
      {
        error: isConfigurationError
          ? 'Dashboard Proxy Misconfigured'
          : 'Monitoring Backend Unavailable',
        message: isConfigurationError
          ? error.message
          : isTimeout
            ? 'Monitoring backend did not respond before the dashboard proxy timeout.'
            : 'Dashboard proxy could not reach the monitoring backend.',
      },
      { status: isConfigurationError ? 500 : 502 },
    );
  } finally {
    clearTimeout(timeout);
  }
}

export async function GET(
  request: Request,
  context: RouteContext,
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function PUT(
  request: Request,
  context: RouteContext,
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function POST(
  request: Request,
  context: RouteContext,
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function PATCH(
  request: Request,
  context: RouteContext,
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function DELETE(
  request: Request,
  context: RouteContext,
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function HEAD(
  request: Request,
  context: RouteContext,
): Promise<Response> {
  return proxyRequest(request, context);
}
