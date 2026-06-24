const DEFAULT_BACKEND_URL = 'http://localhost:8080';
const DEFAULT_DASHBOARD_API_KEY = 'monitoring-dashboard-default-key-change-in-production';

function getBackendBaseUrl(): string {
  return process.env.MONITORING_BACKEND_URL || process.env.NEXT_PUBLIC_API_URL || DEFAULT_BACKEND_URL;
}

function getDashboardApiKey(): string {
  return process.env.MONITORING_DASHBOARD_API_KEY || DEFAULT_DASHBOARD_API_KEY;
}

function buildBackendUrl(pathSegments: string[] | undefined, search: string): string {
  const backendUrl = new URL(getBackendBaseUrl());
  const dashboardPath = '/api/v1/dashboard';
  const suffix = Array.isArray(pathSegments) && pathSegments.length > 0 ? `/${pathSegments.join('/')}` : '';

  backendUrl.pathname = `${dashboardPath}${suffix}`;
  backendUrl.search = search;
  return backendUrl.toString();
}

async function proxyRequest(
  request: Request,
  context: { params?: { path?: string[] } }
): Promise<Response> {
  const resolvedParams = context.params || {};
  const targetUrl = buildBackendUrl(resolvedParams.path, new URL(request.url).search);
  const method = request.method.toUpperCase();

  const headers = new Headers();
  headers.set('Authorization', `Bearer ${getDashboardApiKey()}`);
  headers.set('Accept', request.headers.get('accept') || 'application/json');

  const contentType = request.headers.get('content-type');
  if (contentType) {
    headers.set('Content-Type', contentType);
  }

  const init: RequestInit = {
    method,
    headers,
    cache: 'no-store',
  };

  if (method !== 'GET' && method !== 'HEAD') {
    init.body = await request.text();
  }

  const response = await fetch(targetUrl, init);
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
