import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

const BLOCKED_CUSTOM_DOMAIN = 'metrics.getestimates.pk';
const WORKING_PUBLIC_DASHBOARD_URL = 'https://dashboard-eight-rho-74.vercel.app';

export function middleware(request: NextRequest) {
  if (request.nextUrl.hostname !== BLOCKED_CUSTOM_DOMAIN) {
    return NextResponse.next();
  }

  const redirectUrl = new URL(request.nextUrl.pathname + request.nextUrl.search, WORKING_PUBLIC_DASHBOARD_URL);
  return NextResponse.redirect(redirectUrl, 307);
}

export const config = {
  matcher: ['/((?!_next|favicon.ico).*)'],
};
