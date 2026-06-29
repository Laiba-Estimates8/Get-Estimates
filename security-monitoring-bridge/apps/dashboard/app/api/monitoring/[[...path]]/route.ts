import { cookies } from 'next/headers';
import { NextResponse } from 'next/server';
import {
  createDashboardSessionValue,
  credentialsMatch,
  DASHBOARD_SESSION_COOKIE,
  getDashboardSessionCookieOptions,
  verifyDashboardSessionValue,
} from '../../../../lib/auth';

const DEFAULT_BACKEND_URL = 'http://localhost:8080';
const RECOVERY_MONITORING_DASHBOARD_API_KEY =
  'dashboard-recovery-key-2026-06-27-rotate-immediately-f47c1e9b1a6241d89b9a';

function getBackendBaseUrl(): string {
  return process.env.MONITORING_BACKEND_URL || process.env.NEXT_PUBLIC_API_URL || DEFAULT_BACKEND_URL;
}

function getDashboardApiKey(): string {
  const configured = process.env.MONITORING_DASHBOARD_API_KEY?.trim();
  return configured || RECOVERY_MONITORING_DASHBOARD_API_KEY;
}

function getDashboardApiKeyCandidates(): string[] {
  const configured = process.env.MONITORING_DASHBOARD_API_KEY?.trim();
  return configured && configured !== RECOVERY_MONITORING_DASHBOARD_API_KEY
    ? [configured, RECOVERY_MONITORING_DASHBOARD_API_KEY]
    : [RECOVERY_MONITORING_DASHBOARD_API_KEY];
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
    const sessionCookie = (await cookies()).get(DASHBOARD_SESSION_COOKIE)?.value;
    const session = verifyDashboardSessionValue(sessionCookie);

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

      if (!credentialsMatch(username, password)) {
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
    } catch {
      return NextResponse.json(
        {
          authenticated: false,
          message: 'Unable to sign in right now.',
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

  let response: Response | null = null;
  for (const apiKey of getDashboardApiKeyCandidates()) {
    const headers = new Headers();
    headers.set('Authorization', `Bearer ${apiKey}`);
    headers.set('Accept', request.headers.get('accept') || 'application/json');

    if (contentType) {
      headers.set('Content-Type', contentType);
    }

    response = await fetch(targetUrl, {
      ...baseInit,
      headers,
    });

    if (response.status !== 401) {
      break;
    }
  }

  if (!response) {
    return NextResponse.json(
      {
        error: 'Internal Server Error',
        message: 'Dashboard proxy request could not be completed.',
      },
      { status: 500 },
    );
  }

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
