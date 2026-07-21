import { cookies } from 'next/headers';
import { NextResponse } from 'next/server';
import {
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
    return configured;
  }

  if (process.env.NODE_ENV === 'production') {
    throw new Error('MONITORING_BACKEND_URL must be configured');
  }

  return DEFAULT_LOCAL_BACKEND_URL;
}

function getDashboardApiKey(): string {
  return getRequiredEnv('MONITORING_DASHBOARD_API_KEY');
}

function buildBackendUrl(pathSegments: string[] | undefined, search: string): string {
  const backendUrl = new URL(getBackendBaseUrl());
  const dashboardPath = '/api/v1/dashboard';
  const suffix = Array.isArray(pathSegments) && pathSegments.length > 0 ? `/${pathSegments.join('/')}` : '';

  backendUrl.pathname = `${dashboardPath}${suffix}`;
  backendUrl.search = search;
  return backendUrl.toString();
}

function getPathSegments(context: { params?: { path?: string[] } }): string[] {
  return Array.isArray(context.params?.path) ? context.params!.path! : [];
}

function isAuthRoute(pathSegments: string[]): boolean {
  return pathSegments[0] === 'auth';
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
      const body = (await request.json()) as {
        username?: string;
        password?: string;
      };

      const username = body.username?.trim() || '';
      const password = body.password || '';

      const isValid = credentialsMatch(username, password);

      if (!isValid) {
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
  context: { params?: { path?: string[] } }
): Promise<Response> {
  const pathSegments = getPathSegments(context);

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

  const targetUrl = buildBackendUrl(pathSegments, new URL(request.url).search);
  const method = request.method.toUpperCase();

  const contentType = request.headers.get('content-type');
  const bodyText =
    method !== 'GET' && method !== 'HEAD' ? await request.text() : undefined;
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
  context: { params?: { path?: string[] } }
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function PUT(
  request: Request,
  context: { params?: { path?: string[] } }
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function POST(
  request: Request,
  context: { params?: { path?: string[] } }
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function PATCH(
  request: Request,
  context: { params?: { path?: string[] } }
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function DELETE(
  request: Request,
  context: { params?: { path?: string[] } }
): Promise<Response> {
  return proxyRequest(request, context);
}

export async function HEAD(
  request: Request,
  context: { params?: { path?: string[] } }
): Promise<Response> {
  return proxyRequest(request, context);
}
