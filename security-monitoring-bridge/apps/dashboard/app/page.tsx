'use client';

import { useEffect, useState, type FormEvent } from 'react';
import { formatDistanceToNow } from 'date-fns';
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { SecurityProgramModule, type SecurityProgramPayload } from '../components/security-program-module';

interface ErrorStats {
  totalErrors: number;
  criticalErrors: number;
  highErrors: number;
  avgResolutionTime: number;
  resolvedErrors: number;
  affectedUsers: number;
  crashRate: number;
}

interface TimelineData {
  time: string;
  errors: number;
}

interface TopError {
  type: string;
  count: number;
  lastOccurrence: string;
  resolvedCount: number;
}

interface ErrorLog {
  id: string;
  message?: string;
  severity?: string;
  stackTrace?: string;
  createdAt?: string | null;
  resolvedAt?: string | null;
  context?: Record<string, unknown>;
  customData?: Record<string, unknown>;
}

interface ConnectionStatus {
  id: string;
  name: string;
  category: string;
  status: 'healthy' | 'degraded' | 'down' | 'disabled';
  latencyMs?: number | null;
  lastChecked: string;
  notes?: string;
}

interface LoginFormState {
  username: string;
  password: string;
}

const EMPTY_STATS: ErrorStats = {
  totalErrors: 0,
  criticalErrors: 0,
  highErrors: 0,
  avgResolutionTime: 0,
  resolvedErrors: 0,
  affectedUsers: 0,
  crashRate: 0,
};

const AUTH_STORAGE_KEY = 'get-estimates-monitoring-dashboard-auth';
const DASHBOARD_USERNAME = 'Admin';
const DASHBOARD_PASSWORD = 'Burhan@1234';

const PERIOD_OPTIONS = [
  { value: '5d', label: '5 Days', granularity: 'day' },
  { value: '30d', label: '30 Days', granularity: 'day' },
  { value: '90d', label: '90 Days', granularity: 'day' },
  { value: '180d', label: '180 Days', granularity: 'week' },
  { value: '365d', label: '1 Year', granularity: 'month' },
  { value: '2y', label: '2 Years', granularity: 'month' },
  { value: '5y', label: '5 Years', granularity: 'month' },
] as const;

function getBaseUrl(): string {
  return '/api/monitoring';
}

function getPublicBackendUrl(): string {
  return process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8080';
}

function normalizeSecurityProgram(payload: unknown): SecurityProgramPayload | null {
  if (!payload || typeof payload !== 'object') {
    return null;
  }

  const source = payload as Partial<SecurityProgramPayload>;
  const items = Array.isArray(source.items)
    ? source.items
        .map((item) => ({
          id: String(item?.id ?? ''),
          title: String(item?.title ?? ''),
          description: String(item?.description ?? ''),
          phase: String(item?.phase ?? ''),
          status:
            item?.status === 'completed' || item?.status === 'in_progress' || item?.status === 'manual'
              ? item.status
              : 'completed',
          done: Boolean(item?.done),
          manual: Boolean(item?.manual),
          updatedAt:
            typeof item?.updatedAt === 'string' ? item.updatedAt : new Date().toISOString(),
          evidence: typeof item?.evidence === 'string' ? item.evidence : undefined,
        }))
        .filter((item) => item.id && item.title)
    : [];

  return {
    updatedAt: typeof source.updatedAt === 'string' ? source.updatedAt : new Date().toISOString(),
    completedCount: Number(source.completedCount ?? 0),
    totalCount: Number(source.totalCount ?? items.length),
    manualVerifiedCount: Number(source.manualVerifiedCount ?? 0),
    pendingCount: Number(source.pendingCount ?? 0),
    items,
  };
}

function normalizeStats(payload: unknown): ErrorStats {
  const source = (payload && typeof payload === 'object' && 'stats' in payload
    ? (payload as { stats?: Partial<ErrorStats> }).stats
    : payload) as Partial<ErrorStats> | undefined;

  return {
    totalErrors: source?.totalErrors ?? 0,
    criticalErrors: source?.criticalErrors ?? (source as { criticalCount?: number } | undefined)?.criticalCount ?? 0,
    highErrors: source?.highErrors ?? 0,
    avgResolutionTime: source?.avgResolutionTime ?? 0,
    resolvedErrors: source?.resolvedErrors ?? 0,
    affectedUsers: source?.affectedUsers ?? 0,
    crashRate: source?.crashRate ?? 0,
  };
}

function normalizeTimeline(payload: unknown): TimelineData[] {
  const data = Array.isArray(payload)
    ? payload
    : payload && typeof payload === 'object' && Array.isArray((payload as { data?: unknown[] }).data)
      ? (payload as { data: TimelineData[] }).data
      : [];

  return data
    .map((item) => ({
      time: String(item.time ?? ''),
      errors: Number(item.errors ?? 0),
    }))
    .filter((item) => item.time);
}

function normalizeTopErrors(payload: unknown): TopError[] {
  const data = Array.isArray(payload)
    ? payload
    : payload && typeof payload === 'object' && Array.isArray((payload as { data?: unknown[] }).data)
      ? (payload as { data: TopError[] }).data
      : [];

  return data
    .map((item) => ({
      type: String(item.type ?? 'UnknownError'),
      count: Number(item.count ?? 0),
      lastOccurrence: String(item.lastOccurrence ?? new Date().toISOString()),
      resolvedCount: Number(item.resolvedCount ?? 0),
    }))
    .filter((item) => item.type);
}

function normalizeErrorLogs(payload: unknown): ErrorLog[] {
  if (!Array.isArray(payload)) {
    return [];
  }

  return payload.map((item) => ({
    id: String(item.id ?? ''),
    message: typeof item.message === 'string' ? item.message : undefined,
    severity: typeof item.severity === 'string' ? item.severity : undefined,
    stackTrace: typeof item.stackTrace === 'string' ? item.stackTrace : undefined,
    createdAt:
      typeof item.createdAt === 'string'
        ? item.createdAt
        : item.createdAt == null
          ? null
          : String(item.createdAt),
    resolvedAt:
      typeof item.resolvedAt === 'string'
        ? item.resolvedAt
        : item.resolvedAt == null
          ? null
          : String(item.resolvedAt),
    context: item.context && typeof item.context === 'object' ? item.context as Record<string, unknown> : undefined,
    customData:
      item.customData && typeof item.customData === 'object'
        ? item.customData as Record<string, unknown>
        : undefined,
  })).filter((item) => item.id);
}

function normalizeConnections(payload: unknown): ConnectionStatus[] {
  const data = Array.isArray(payload)
    ? payload
    : payload && typeof payload === 'object' && Array.isArray((payload as { connections?: unknown[] }).connections)
      ? (payload as { connections: ConnectionStatus[] }).connections
      : [];

  return data
    .map((item) => ({
      id: String(item.id ?? ''),
      name: String(item.name ?? 'Unknown service'),
      category: String(item.category ?? 'Service'),
      status:
        item.status === 'healthy' || item.status === 'degraded' || item.status === 'down' || item.status === 'disabled'
          ? item.status
          : 'degraded',
      latencyMs:
        typeof item.latencyMs === 'number'
          ? item.latencyMs
          : item.latencyMs == null
            ? null
            : Number(item.latencyMs),
      lastChecked:
        typeof item.lastChecked === 'string'
          ? item.lastChecked
          : item.lastChecked == null
            ? new Date().toISOString()
            : String(item.lastChecked),
      notes: typeof item.notes === 'string' ? item.notes : undefined,
    }))
    .filter((item) => item.id);
}

function formatTimestamp(value?: string | null): string {
  if (!value) {
    return 'Unknown time';
  }

  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return 'Unknown time';
  }

  return formatDistanceToNow(date, { addSuffix: true });
}

function formatShortDate(value?: string | null): string {
  if (!value) {
    return '';
  }

  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return '';
  }

  return date.toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
  });
}

function getPeriodLabel(period: string): string {
  return PERIOD_OPTIONS.find((option) => option.value === period)?.label || 'Last 24 hours';
}

function getTimelineGranularity(period: string): string {
  return PERIOD_OPTIONS.find((option) => option.value === period)?.granularity || 'day';
}

function getStatusTone(status: ConnectionStatus['status']): string {
  switch (status) {
    case 'healthy':
      return 'bg-emerald-100 text-emerald-800 border-emerald-200';
    case 'degraded':
      return 'bg-amber-100 text-amber-800 border-amber-200';
    case 'disabled':
      return 'bg-slate-100 text-slate-700 border-slate-200';
    default:
      return 'bg-rose-100 text-rose-800 border-rose-200';
  }
}

function TopErrorTick({
  x,
  y,
  payload,
  errors,
}: {
  x?: number;
  y?: number;
  payload?: { value?: string };
  errors: TopError[];
}) {
  const value = payload?.value || '';
  const item = errors.find((entry) => entry.type === value);
  const dateLabel = formatShortDate(item?.lastOccurrence);

  if (typeof x !== 'number' || typeof y !== 'number') {
    return null;
  }

  return (
    <g transform={`translate(${x},${y})`}>
      <text
        x={0}
        y={16}
        textAnchor="middle"
        fill="#64748b"
        fontSize={12}
        fontWeight={600}
      >
        {value}
      </text>
      <text
        x={0}
        y={34}
        textAnchor="middle"
        fill="#94a3b8"
        fontSize={11}
      >
        {dateLabel}
      </text>
    </g>
  );
}

export default function Dashboard() {
  const [stats, setStats] = useState<ErrorStats>(EMPTY_STATS);
  const [timeline, setTimeline] = useState<TimelineData[]>([]);
  const [topErrors, setTopErrors] = useState<TopError[]>([]);
  const [connections, setConnections] = useState<ConnectionStatus[]>([]);
  const [expandedErrorType, setExpandedErrorType] = useState<string | null>(null);
  const [errorLogsByType, setErrorLogsByType] = useState<Record<string, ErrorLog[]>>({});
  const [loadingLogsType, setLoadingLogsType] = useState<string | null>(null);
  const [logsError, setLogsError] = useState<string | null>(null);
  const [securityProgram, setSecurityProgram] = useState<SecurityProgramPayload | null>(null);
  const [dashboardError, setDashboardError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [authChecked, setAuthChecked] = useState(false);
  const [isAuthenticated, setIsAuthenticated] = useState(false);
  const [loginError, setLoginError] = useState<string | null>(null);
  const [resolvingErrorId, setResolvingErrorId] = useState<string | null>(null);
  const [selectedPeriod, setSelectedPeriod] = useState<string>('5d');
  const [loginForm, setLoginForm] = useState<LoginFormState>({
    username: '',
    password: '',
  });

  useEffect(() => {
    const savedAuth = window.localStorage.getItem(AUTH_STORAGE_KEY) === 'true';
    setIsAuthenticated(savedAuth);
    setAuthChecked(true);
  }, []);

  useEffect(() => {
    if (!authChecked || !isAuthenticated) {
      setLoading(false);
      return;
    }

    fetchDashboardData();
    const refreshMs = selectedPeriod === '5y' ? 5 * 60 * 1000 : 30 * 1000;
    const interval = window.setInterval(fetchDashboardData, refreshMs);
    return () => window.clearInterval(interval);
  }, [authChecked, isAuthenticated, selectedPeriod]);

  const fetchDashboardData = async () => {
    try {
      setDashboardError(null);
      const baseUrl = getBaseUrl();
      const period = selectedPeriod;
      const granularity = getTimelineGranularity(period);
      const [statsRes, timelineRes, topErrorsRes, connectionsRes, securityProgramRes] = await Promise.all([
        fetch(`${baseUrl}/stats?period=${encodeURIComponent(period)}`),
        fetch(`${baseUrl}/errors/timeline?period=${encodeURIComponent(period)}&granularity=${encodeURIComponent(granularity)}`),
        fetch(`${baseUrl}/errors/trending?period=${encodeURIComponent(period)}`),
        fetch(`${baseUrl}/connections`),
        fetch(`${baseUrl}/security-program`),
      ]);

      const issues: string[] = [];

      if (statsRes.ok) {
        setStats(normalizeStats(await statsRes.json()));
      } else {
        setStats(EMPTY_STATS);
        issues.push('metrics');
      }

      if (timelineRes.ok) {
        setTimeline(normalizeTimeline(await timelineRes.json()));
      } else {
        setTimeline([]);
        issues.push('timeline');
      }

      if (topErrorsRes.ok) {
        setTopErrors(normalizeTopErrors(await topErrorsRes.json()));
      } else {
        setTopErrors([]);
        issues.push('top errors');
      }

      if (connectionsRes.ok) {
        setConnections(normalizeConnections(await connectionsRes.json()));
      } else {
        setConnections([]);
        issues.push('connections');
      }

      if (securityProgramRes.ok) {
        setSecurityProgram(normalizeSecurityProgram(await securityProgramRes.json()));
      } else {
        setSecurityProgram(null);
        issues.push('security program');
      }

      if (issues.length > 0) {
        setDashboardError(`Some dashboard data could not load: ${issues.join(', ')}.`);
      }
    } catch (error) {
      console.error('Failed to fetch dashboard data:', error);
      setStats(EMPTY_STATS);
      setTimeline([]);
      setTopErrors([]);
      setConnections([]);
      setSecurityProgram(null);
      setDashboardError('Dashboard data is unavailable right now. Showing cached empty state.');
    } finally {
      setLoading(false);
    }
  };

  const handleLogin = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();

    const username = loginForm.username.trim();
    const password = loginForm.password;

    if (username === DASHBOARD_USERNAME && password === DASHBOARD_PASSWORD) {
      window.localStorage.setItem(AUTH_STORAGE_KEY, 'true');
      setIsAuthenticated(true);
      setLoginError(null);
      setLoading(true);
      return;
    }

    setLoginError('Invalid admin credentials.');
  };

  const handleLogout = () => {
    window.localStorage.removeItem(AUTH_STORAGE_KEY);
    setIsAuthenticated(false);
    setStats(EMPTY_STATS);
    setTimeline([]);
    setTopErrors([]);
    setConnections([]);
    setSecurityProgram(null);
    setDashboardError(null);
    setExpandedErrorType(null);
  };

  const toggleErrorRow = async (errorType: string) => {
    if (expandedErrorType === errorType) {
      setExpandedErrorType(null);
      return;
    }

    setExpandedErrorType(errorType);
    setLogsError(null);

    if (errorLogsByType[errorType]) {
      return;
    }

    setLoadingLogsType(errorType);

    try {
      const response = await fetch(
        `${getBaseUrl()}/errors/logs?errorType=${encodeURIComponent(errorType)}&limit=5`
      );

      if (!response.ok) {
        throw new Error(`Failed to fetch logs for ${errorType}`);
      }

      const payload = await response.json();
      setErrorLogsByType((current) => ({
        ...current,
        [errorType]: normalizeErrorLogs(payload),
      }));
    } catch (error) {
      console.error('Failed to fetch error logs:', error);
      setLogsError('Could not load error logs right now.');
      setErrorLogsByType((current) => ({
        ...current,
        [errorType]: [],
      }));
    } finally {
      setLoadingLogsType(null);
    }
  };

  const resolveError = async (errorId: string, errorType: string) => {
    try {
      setResolvingErrorId(errorId);
      const response = await fetch(`${getBaseUrl()}/errors/${encodeURIComponent(errorId)}/resolve`, {
        method: 'PATCH',
      });

      if (!response.ok) {
        throw new Error(`Failed to resolve ${errorId}`);
      }

      setErrorLogsByType((current) => ({
        ...current,
        [errorType]: (current[errorType] || []).map((log) =>
          log.id === errorId ? { ...log, resolvedAt: new Date().toISOString() } : log
        ),
      }));

      await fetchDashboardData();
    } catch (error) {
      console.error('Failed to resolve error:', error);
      setLogsError('Could not mark the error as resolved right now.');
    } finally {
      setResolvingErrorId(null);
    }
  };

  if (!authChecked) {
    return (
      <div className="flex h-screen items-center justify-center bg-gradient-to-br from-blue-50 via-white to-indigo-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative h-16 w-16">
            <div className="absolute inset-0 rounded-full border-4 border-blue-200"></div>
            <div className="absolute inset-0 rounded-full border-4 border-transparent border-t-blue-600 animate-spin"></div>
          </div>
          <p className="text-sm font-medium text-slate-600">Loading dashboard...</p>
        </div>
      </div>
    );
  }

  if (!isAuthenticated) {
    return (
      <div className="min-h-screen bg-gradient-to-br from-slate-950 via-slate-900 to-sky-950 text-white">
        <div className="mx-auto flex min-h-screen max-w-7xl flex-col justify-center px-6 py-16 lg:flex-row lg:items-center lg:gap-16">
          <div className="max-w-xl">
            <p className="text-sm font-semibold uppercase tracking-[0.35em] text-sky-300">Get Estimates</p>
            <h1 className="mt-4 text-4xl font-black tracking-tight text-white sm:text-6xl">
              Secure Error Monitoring
            </h1>
            <p className="mt-6 text-lg leading-8 text-slate-300">
              Sign in to review application health, dashboard connections, and historical trends.
            </p>
            <div className="mt-10 grid gap-4 sm:grid-cols-3">
              <div className="rounded-2xl border border-white/10 bg-white/5 p-4">
                <p className="text-xs uppercase tracking-[0.25em] text-slate-400">Access</p>
                <p className="mt-2 text-sm font-semibold">Admin only</p>
              </div>
              <div className="rounded-2xl border border-white/10 bg-white/5 p-4">
                <p className="text-xs uppercase tracking-[0.25em] text-slate-400">Data</p>
                <p className="mt-2 text-sm font-semibold">Protected reporting</p>
              </div>
              <div className="rounded-2xl border border-white/10 bg-white/5 p-4">
                <p className="text-xs uppercase tracking-[0.25em] text-slate-400">Range</p>
                <p className="mt-2 text-sm font-semibold">5 days to 5 years</p>
              </div>
            </div>
          </div>

          <div className="mt-12 w-full max-w-md rounded-3xl border border-white/10 bg-white/10 p-8 shadow-2xl shadow-sky-950/30 backdrop-blur-xl lg:mt-0">
            <div className="mb-6">
              <p className="text-sm font-semibold uppercase tracking-[0.25em] text-sky-200">Login</p>
              <h2 className="mt-2 text-2xl font-bold text-white">Admin access</h2>
              <p className="mt-2 text-sm text-slate-300">Use the credentials configured in the codebase.</p>
            </div>

            <form className="space-y-4" onSubmit={handleLogin}>
              <label className="block">
                <span className="mb-2 block text-sm font-medium text-slate-200">Username</span>
                <input
                  value={loginForm.username}
                  onChange={(event) =>
                    setLoginForm((current) => ({ ...current, username: event.target.value }))
                  }
                  className="w-full rounded-2xl border border-white/10 bg-slate-950/40 px-4 py-3 text-white outline-none ring-0 placeholder:text-slate-500 focus:border-sky-400"
                  autoComplete="username"
                />
              </label>

              <label className="block">
                <span className="mb-2 block text-sm font-medium text-slate-200">Password</span>
                <input
                  type="password"
                  value={loginForm.password}
                  onChange={(event) =>
                    setLoginForm((current) => ({ ...current, password: event.target.value }))
                  }
                  className="w-full rounded-2xl border border-white/10 bg-slate-950/40 px-4 py-3 text-white outline-none ring-0 placeholder:text-slate-500 focus:border-sky-400"
                  autoComplete="current-password"
                />
              </label>

              {loginError ? (
                <div className="rounded-2xl border border-rose-400/30 bg-rose-500/10 px-4 py-3 text-sm text-rose-100">
                  {loginError}
                </div>
              ) : null}

              <button
                type="submit"
                className="w-full rounded-2xl bg-gradient-to-r from-sky-500 to-cyan-400 px-4 py-3 font-semibold text-slate-950 shadow-lg shadow-cyan-950/20 transition-transform hover:scale-[1.01]"
              >
                Sign In
              </button>
            </form>
          </div>
        </div>
      </div>
    );
  }

  if (loading) {
    return (
      <div className="flex h-screen items-center justify-center bg-gradient-to-br from-blue-50 via-white to-indigo-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative h-16 w-16">
            <div className="absolute inset-0 rounded-full border-4 border-blue-200"></div>
            <div className="absolute inset-0 rounded-full border-4 border-transparent border-t-blue-600 animate-spin"></div>
          </div>
          <p className="text-sm font-medium text-slate-600">Loading dashboard...</p>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-50 via-white to-indigo-50">
      <header className="sticky top-0 z-40 border-b border-blue-100 bg-white/90 shadow-sm backdrop-blur-xl">
        <div className="mx-auto max-w-7xl px-6 py-6">
          <div className="flex items-center justify-between">
            <div>
              <div className="flex items-center gap-3">
                <div className="flex h-10 w-10 items-center justify-center rounded-xl bg-gradient-to-br from-blue-500 to-indigo-600">
                  <span className="font-bold text-white">E</span>
                </div>
                <h1 className="bg-gradient-to-r from-blue-600 to-indigo-600 bg-clip-text text-2xl font-bold text-transparent">
                  Error Monitoring
                </h1>
              </div>
              <p className="mt-1 text-sm text-slate-500">
                Real-time error tracking & analytics • {getPeriodLabel(selectedPeriod)}
              </p>
            </div>
            <div className="flex items-center gap-3">
              <label className="flex items-center gap-2 rounded-2xl border border-slate-200 bg-white px-4 py-2 shadow-sm">
                <span className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Range</span>
                <select
                  value={selectedPeriod}
                  onChange={(event) => setSelectedPeriod(event.target.value)}
                  className="bg-transparent text-sm font-semibold text-slate-900 outline-none"
                >
                  {PERIOD_OPTIONS.map((option) => (
                    <option key={option.value} value={option.value}>
                      {option.label}
                    </option>
                  ))}
                </select>
              </label>
              <button
                type="button"
                onClick={handleLogout}
                className="rounded-2xl border border-slate-200 bg-white px-4 py-2 text-sm font-semibold text-slate-700 shadow-sm transition-colors hover:border-red-200 hover:text-red-700"
              >
                Logout
              </button>
            </div>
          </div>
        </div>
      </header>

      <main className="mx-auto max-w-7xl px-6 py-10">
        {dashboardError ? (
          <div className="mb-8 rounded-2xl border border-amber-200 bg-amber-50 px-5 py-4 text-sm text-amber-900 shadow-sm">
            <div className="flex items-start gap-3">
              <span className="text-lg">⚠️</span>
              <div>
                <p className="font-semibold">Dashboard connection issue</p>
                <p className="mt-1">{dashboardError}</p>
              </div>
            </div>
          </div>
        ) : null}

        <div className="mb-10 grid grid-cols-1 gap-5 md:grid-cols-2 lg:grid-cols-3">
          <MetricCard
            label="Total Errors"
            value={stats.totalErrors}
            icon="📊"
            gradientFrom="from-blue-500"
            gradientTo="to-blue-600"
            lightFrom="from-blue-50"
            lightTo="to-blue-100"
            subtitle={getPeriodLabel(selectedPeriod)}
          />
          <MetricCard
            label="Critical Errors"
            value={stats.criticalErrors}
            icon="⚠️"
            gradientFrom="from-red-500"
            gradientTo="to-rose-600"
            lightFrom="from-red-50"
            lightTo="to-rose-100"
            subtitle={getPeriodLabel(selectedPeriod)}
          />
          <MetricCard
            label="Crash Rate"
            value={`${stats.crashRate.toFixed(2)}%`}
            icon="💥"
            gradientFrom="from-orange-500"
            gradientTo="to-red-600"
            lightFrom="from-orange-50"
            lightTo="to-red-100"
            subtitle={getPeriodLabel(selectedPeriod)}
          />
          <MetricCard
            label="Affected Users"
            value={stats.affectedUsers}
            icon="👥"
            gradientFrom="from-purple-500"
            gradientTo="to-pink-600"
            lightFrom="from-purple-50"
            lightTo="to-pink-100"
            subtitle={getPeriodLabel(selectedPeriod)}
          />
          <MetricCard
            label="High Severity"
            value={stats.highErrors}
            icon="🔴"
            gradientFrom="from-rose-500"
            gradientTo="to-red-600"
            lightFrom="from-rose-50"
            lightTo="to-red-100"
            subtitle={getPeriodLabel(selectedPeriod)}
          />
          <MetricCard
            label="Avg Resolution Time"
            value={`${stats.avgResolutionTime.toFixed(1)}h`}
            icon="⏱️"
            gradientFrom="from-teal-500"
            gradientTo="to-emerald-600"
            lightFrom="from-teal-50"
            lightTo="to-emerald-100"
            subtitle={
              stats.resolvedErrors > 0
                ? `${getPeriodLabel(selectedPeriod)} • ${stats.resolvedErrors} resolved`
                : `${getPeriodLabel(selectedPeriod)} • mark errors resolved to calculate`
            }
          />
        </div>

        <div className="mb-10 grid grid-cols-1 gap-6 lg:grid-cols-2">
          <div className="rounded-2xl border border-slate-200 bg-white p-7 shadow-lg transition-shadow hover:shadow-xl">
            <div className="mb-6 flex items-center justify-between">
              <div>
                <h2 className="text-lg font-bold text-slate-900">Error Timeline</h2>
                <p className="mt-1 text-xs text-slate-500">{getPeriodLabel(selectedPeriod)}</p>
              </div>
              <div className="text-3xl">📈</div>
            </div>
            {timeline.length === 0 ? (
              <EmptyChartState message="No timeline data yet." />
            ) : (
              <ResponsiveContainer width="100%" height={300}>
                <AreaChart data={timeline} margin={{ top: 10, right: 30, left: 0, bottom: 0 }}>
                  <defs>
                    <linearGradient id="colorErrors" x1="0" y1="0" x2="0" y2="1">
                      <stop offset="5%" stopColor="#3b82f6" stopOpacity={0.3} />
                      <stop offset="95%" stopColor="#3b82f6" stopOpacity={0} />
                    </linearGradient>
                  </defs>
                  <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" vertical={false} />
                  <XAxis dataKey="time" stroke="#94a3b8" style={{ fontSize: '12px' }} />
                  <YAxis stroke="#94a3b8" style={{ fontSize: '12px' }} />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: '#fff',
                      border: '2px solid #3b82f6',
                      borderRadius: '12px',
                      boxShadow: '0 10px 25px rgba(0,0,0,0.1)',
                      padding: '12px 16px',
                    }}
                    cursor={{ stroke: '#3b82f6', strokeWidth: 2 }}
                  />
                  <Area
                    type="monotone"
                    dataKey="errors"
                    stroke="#3b82f6"
                    strokeWidth={3}
                    fillOpacity={1}
                    fill="url(#colorErrors)"
                    dot={{ fill: '#3b82f6', r: 5, strokeWidth: 2, stroke: '#fff' }}
                    activeDot={{ r: 7 }}
                  />
                </AreaChart>
              </ResponsiveContainer>
            )}
          </div>

          <div className="rounded-2xl border border-slate-200 bg-white p-7 shadow-lg transition-shadow hover:shadow-xl">
            <div className="mb-6 flex items-center justify-between">
              <div>
                <h2 className="text-lg font-bold text-slate-900">Top Error Types</h2>
                <p className="mt-1 text-xs text-slate-500">
                  By occurrence • {getPeriodLabel(selectedPeriod)}
                </p>
              </div>
              <div className="text-3xl">📊</div>
            </div>
            {topErrors.length === 0 ? (
              <EmptyChartState message="No error groups available yet." />
            ) : (
              <ResponsiveContainer width="100%" height={300}>
                <BarChart data={topErrors.slice(0, 5)} margin={{ top: 10, right: 24, left: 0, bottom: 0 }}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" vertical={false} />
                  <XAxis
                    dataKey="type"
                    height={52}
                    interval={0}
                    tick={<TopErrorTick errors={topErrors.slice(0, 5)} />}
                    stroke="#94a3b8"
                    style={{ fontSize: '12px' }}
                  />
                  <YAxis stroke="#94a3b8" style={{ fontSize: '12px' }} />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: '#fff',
                      border: '2px solid #ef4444',
                      borderRadius: '12px',
                      boxShadow: '0 10px 25px rgba(0,0,0,0.1)',
                      padding: '12px 16px',
                    }}
                    cursor={{ fill: 'rgba(239, 68, 68, 0.1)' }}
                  />
                  <Bar dataKey="count" fill="#ef4444" radius={[12, 12, 0, 0]} maxBarSize={72} />
                </BarChart>
              </ResponsiveContainer>
            )}
          </div>
        </div>

        <div className="mb-10 overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-lg transition-shadow hover:shadow-xl">
          <div className="border-b border-slate-200 bg-gradient-to-r from-slate-50 to-cyan-50 px-8 py-6">
            <div className="flex flex-col gap-2 md:flex-row md:items-end md:justify-between">
              <div>
                <h2 className="text-lg font-bold text-slate-900">Connection Status</h2>
                <p className="mt-1 text-xs text-slate-500">
                  {connections.length} monitored services and application links
                </p>
              </div>
              <div className="flex gap-3 text-xs font-semibold">
                <span className="rounded-full border border-emerald-200 bg-emerald-50 px-3 py-1 text-emerald-700">
                  {connections.filter((item) => item.status === 'healthy').length} healthy
                </span>
                <span className="rounded-full border border-amber-200 bg-amber-50 px-3 py-1 text-amber-700">
                  {connections.filter((item) => item.status === 'degraded').length} degraded
                </span>
                <span className="rounded-full border border-slate-200 bg-slate-50 px-3 py-1 text-slate-600">
                  {connections.filter((item) => item.status === 'disabled').length} disabled
                </span>
              </div>
            </div>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-slate-200">
              <thead>
                <tr className="bg-slate-50">
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    System
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Category
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Status
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Latency
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Last Checked
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Notes
                  </th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-200">
                {connections.length === 0 ? (
                  <tr>
                    <td colSpan={6} className="px-8 py-12 text-center">
                      <p className="text-sm font-medium text-slate-500">No connection status available yet.</p>
                    </td>
                  </tr>
                ) : (
                  connections.map((connection) => (
                    <tr key={connection.id} className="hover:bg-slate-50/70">
                      <td className="whitespace-nowrap px-8 py-4">
                        <div className="flex flex-col">
                          <span className="text-sm font-semibold text-slate-900">{connection.name}</span>
                          <span className="text-xs text-slate-400">{connection.id}</span>
                        </div>
                      </td>
                      <td className="whitespace-nowrap px-8 py-4 text-sm font-medium text-slate-600">
                        {connection.category}
                      </td>
                      <td className="whitespace-nowrap px-8 py-4">
                        <span
                          className={`inline-flex items-center rounded-full border px-3 py-1 text-xs font-bold uppercase tracking-wider ${getStatusTone(
                            connection.status
                          )}`}
                        >
                          {connection.status}
                        </span>
                      </td>
                      <td className="whitespace-nowrap px-8 py-4 text-sm font-medium text-slate-600">
                        {typeof connection.latencyMs === 'number' ? `${connection.latencyMs}ms` : 'n/a'}
                      </td>
                      <td className="whitespace-nowrap px-8 py-4 text-sm font-medium text-slate-600">
                        {formatTimestamp(connection.lastChecked)}
                      </td>
                      <td className="px-8 py-4 text-sm text-slate-500">
                        {connection.notes || 'No additional notes.'}
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>

        {/* Security Features Footer */}
        <div className="mb-10 rounded-2xl border border-blue-200 bg-gradient-to-r from-blue-50 to-indigo-50 p-8 shadow-lg">
          <div>
            {/* Header */}
            <div className="mb-8">
              <h3 className="mb-2 text-lg font-bold text-slate-900">🔐 Security & Compliance</h3>
              <p className="text-sm text-slate-600">Enterprise-grade security with continuous improvements</p>
            </div>

            {/* Built-In Security Features */}
            <div className="mb-8">
              <h4 className="mb-4 text-sm font-semibold text-slate-900">✅ Built-In Security Features</h4>
              <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-5">
                <div className="flex flex-col items-center rounded-xl border border-blue-200 bg-white p-4 transition-shadow hover:shadow-md">
                  <div className="mb-2 text-3xl">🔐</div>
                  <h4 className="text-center text-sm font-semibold text-slate-900">Request Auth</h4>
                  <p className="mt-1 text-center text-xs text-slate-600">HMAC-SHA256</p>
                  <p className="text-center text-xs text-slate-600">Firebase Tokens</p>
                </div>

                <div className="flex flex-col items-center rounded-xl border border-purple-200 bg-white p-4 transition-shadow hover:shadow-md">
                  <div className="mb-2 text-3xl">📱</div>
                  <h4 className="text-center text-sm font-semibold text-slate-900">Device Integrity</h4>
                  <p className="mt-1 text-center text-xs text-slate-600">Jailbreak Detection</p>
                  <p className="text-center text-xs text-slate-600">Root Detection</p>
                </div>

                <div className="flex flex-col items-center rounded-xl border border-green-200 bg-white p-4 transition-shadow hover:shadow-md">
                  <div className="mb-2 text-3xl">🌐</div>
                  <h4 className="text-center text-sm font-semibold text-slate-900">Network Security</h4>
                  <p className="mt-1 text-center text-xs text-slate-600">HTTPS + TLS</p>
                  <p className="text-center text-xs text-slate-600">Rate Limiting</p>
                </div>

                <div className="flex flex-col items-center rounded-xl border border-orange-200 bg-white p-4 transition-shadow hover:shadow-md">
                  <div className="mb-2 text-3xl">🛡️</div>
                  <h4 className="text-center text-sm font-semibold text-slate-900">Data Protection</h4>
                  <p className="mt-1 text-center text-xs text-slate-600">Encryption at Rest</p>
                  <p className="text-center text-xs text-slate-600">PII Redaction</p>
                </div>

                <div className="flex flex-col items-center rounded-xl border border-red-200 bg-white p-4 transition-shadow hover:shadow-md">
                  <div className="mb-2 text-3xl">📊</div>
                  <h4 className="text-center text-sm font-semibold text-slate-900">Monitoring</h4>
                  <p className="mt-1 text-center text-xs text-slate-600">Audit Logging</p>
                  <p className="text-center text-xs text-slate-600">Real-time Alerts</p>
                </div>
              </div>
            </div>

            <SecurityProgramModule program={securityProgram} />

            {/* Footer Stats */}
            <div className="border-t border-blue-200 pt-6">
              <div className="grid grid-cols-2 gap-4 text-center md:grid-cols-4">
                <div>
                  <p className="text-2xl font-bold text-emerald-600">
                    {securityProgram ? `${securityProgram.completedCount}/${securityProgram.totalCount}` : '0/0'}
                  </p>
                  <p className="text-xs text-slate-600">Measures Implemented</p>
                </div>
                <div>
                  <p className="text-2xl font-bold text-blue-600">✅</p>
                  <p className="text-xs text-slate-600">Production Ready</p>
                </div>
                <div>
                  <p className="text-2xl font-bold text-amber-600">
                    {securityProgram ? securityProgram.pendingCount : 0}
                  </p>
                  <p className="text-xs text-slate-600">Phases Remaining</p>
                </div>
                <div className="hidden md:block">
                  <p className="text-2xl font-bold text-slate-600">24/7</p>
                  <p className="text-xs text-slate-600">Monitoring</p>
                </div>
              </div>
            </div>
          </div>
        </div>

        <div className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-lg transition-shadow hover:shadow-xl">
          <div className="border-b border-slate-200 bg-gradient-to-r from-slate-50 to-blue-50 px-8 py-6">
            <div className="flex items-center gap-3">
              <h2 className="text-lg font-bold text-slate-900">Recent Errors</h2>
              <span className="rounded-full bg-blue-100 px-3 py-1 text-sm font-semibold text-blue-700">
                {topErrors.length}
              </span>
            </div>
          </div>
          <div className="overflow-x-auto">
            <table className="min-w-full divide-y divide-slate-200">
              <thead>
                <tr className="bg-slate-50">
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Error Type
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Count
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Last Seen
                  </th>
                  <th className="px-8 py-4 text-left text-xs font-bold uppercase tracking-wider text-slate-700">
                    Status
                  </th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-200">
                {topErrors.length === 0 ? (
                  <tr>
                    <td colSpan={4} className="px-8 py-12 text-center">
                      <div className="flex flex-col items-center gap-3">
                        <span className="text-4xl">✨</span>
                        <p className="text-sm font-medium text-slate-500">No errors recorded yet.</p>
                      </div>
                    </td>
                  </tr>
                ) : (
                  topErrors.map((error) => {
                    const isExpanded = expandedErrorType === error.type;
                    const logs = errorLogsByType[error.type] || [];

                  return (
                    <>
                      {(() => {
                        const resolvedLabel =
                          error.count > 0 && error.resolvedCount >= error.count ? 'Resolved' : 'Active';
                        const statusClasses =
                          resolvedLabel === 'Resolved'
                            ? 'from-emerald-100 to-green-100 text-emerald-700'
                            : 'from-amber-100 to-orange-100 text-amber-700';
                        const statusDot =
                          resolvedLabel === 'Resolved' ? 'bg-emerald-600' : 'bg-amber-600';

                        return (
                        <tr
                          key={error.type}
                          className="cursor-pointer transition-colors duration-150 hover:bg-blue-50/50"
                          onClick={() => toggleErrorRow(error.type)}
                        >
                          <td className="whitespace-nowrap px-8 py-4">
                            <span className="inline-flex items-center gap-3">
                              <span className="h-3 w-3 rounded-full bg-gradient-to-br from-red-400 to-rose-500 shadow-sm"></span>
                              <span className="text-sm font-semibold text-slate-900">{error.type}</span>
                            </span>
                          </td>
                          <td className="whitespace-nowrap px-8 py-4">
                            <span className="inline-flex items-center justify-center rounded-full bg-gradient-to-r from-red-100 to-rose-100 px-3 py-1 text-xs font-bold text-red-700 shadow-sm">
                              {error.count}
                            </span>
                          </td>
                          <td className="whitespace-nowrap px-8 py-4 text-sm font-medium text-slate-600">
                            {formatTimestamp(error.lastOccurrence)}
                          </td>
                          <td className="whitespace-nowrap px-8 py-4">
                            <div className="flex items-center justify-between gap-4">
                              <span className={`inline-flex items-center gap-2 rounded-full bg-gradient-to-r px-3 py-1 text-xs font-bold shadow-sm ${statusClasses}`}>
                                <span className={`h-2 w-2 rounded-full ${statusDot}`}></span>
                                {resolvedLabel}
                              </span>
                              <span className="text-xs font-semibold text-slate-400">
                                {isExpanded ? 'Hide logs' : 'Show logs'}
                              </span>
                            </div>
                          </td>
                        </tr>
                        );
                      })()}
                        {isExpanded && (
                          <tr key={`${error.type}-details`} className="bg-slate-50/80">
                            <td colSpan={4} className="px-8 py-6">
                              <div className="space-y-4 rounded-2xl border border-slate-200 bg-white p-5">
                                <div className="flex items-center justify-between">
                                  <div>
                                    <h3 className="text-sm font-bold text-slate-900">Recent Logs</h3>
                                    <p className="mt-1 text-xs text-slate-500">{error.type}</p>
                                  </div>
                                </div>

                                {loadingLogsType === error.type ? (
                                  <p className="text-sm text-slate-500">Loading logs...</p>
                                ) : logsError ? (
                                  <p className="text-sm text-red-600">{logsError}</p>
                                ) : logs.length === 0 ? (
                                  <p className="text-sm text-slate-500">No log entries found for this error type.</p>
                                ) : (
                                  <div className="space-y-3">
                                    {logs.map((log) => (
                                      <div key={log.id} className="rounded-xl border border-slate-200 bg-slate-50 p-4">
                                        <div className="flex flex-wrap items-center gap-3">
                                          <span className="rounded-full bg-slate-200 px-2.5 py-1 text-xs font-semibold uppercase text-slate-700">
                                            {log.severity || 'unknown'}
                                          </span>
                                          <span className="text-xs font-medium text-slate-500">
                                            {formatTimestamp(log.createdAt)}
                                          </span>
                                          <span className="rounded-full bg-slate-200 px-2.5 py-1 text-xs font-semibold uppercase text-slate-700">
                                            {log.resolvedAt ? 'resolved' : 'open'}
                                          </span>
                                          <span className="text-xs text-slate-400">{log.id}</span>
                                        </div>
                                        <p className="mt-3 text-sm font-medium text-slate-800">
                                          {log.message || 'No error message provided.'}
                                        </p>
                                        {log.stackTrace && (
                                          <pre className="mt-3 overflow-x-auto rounded-lg bg-slate-900 p-4 text-xs leading-5 text-slate-100">
                                            {log.stackTrace}
                                          </pre>
                                        )}
                                        <div className="mt-3 flex items-center justify-between gap-3">
                                          <p className="text-xs text-slate-500">
                                            {log.resolvedAt
                                              ? `Resolved ${formatTimestamp(log.resolvedAt)}`
                                              : 'Not resolved yet'}
                                          </p>
                                          {!log.resolvedAt ? (
                                            <button
                                              type="button"
                                              disabled={resolvingErrorId === log.id}
                                              onClick={(event) => {
                                                event.stopPropagation();
                                                resolveError(log.id, error.type);
                                              }}
                                              className="rounded-full border border-emerald-200 bg-emerald-50 px-3 py-1 text-xs font-semibold text-emerald-700 transition-colors hover:border-emerald-300 hover:bg-emerald-100 disabled:cursor-not-allowed disabled:opacity-60"
                                            >
                                              {resolvingErrorId === log.id ? 'Resolving...' : 'Mark resolved'}
                                            </button>
                                          ) : null}
                                        </div>
                                      </div>
                                    ))}
                                  </div>
                                )}
                              </div>
                            </td>
                          </tr>
                        )}
                      </>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
        </div>

      {/* Site Footer */}
      <footer className="mt-4 border-t border-slate-200 bg-white px-8 py-6">
        <div className="flex flex-col items-center justify-between gap-2 text-xs text-slate-500 md:flex-row">
          <span>© {new Date().getFullYear()} Get Estimates — Error Monitoring System</span>
          <div className="flex gap-4">
            <a href="/privacy" className="hover:text-blue-600 hover:underline">Privacy Policy</a>
            <a href={`${getPublicBackendUrl()}/health`} target="_blank" rel="noopener noreferrer" className="hover:text-emerald-600 hover:underline">API Health</a>
          </div>
        </div>
      </footer>
      </main>
    </div>
  );
}

interface MetricCardProps {
  label: string;
  value: number | string;
  icon: string;
  gradientFrom: string;
  gradientTo: string;
  lightFrom: string;
  lightTo: string;
  subtitle?: string;
}

function MetricCard({ label, value, icon, gradientFrom, gradientTo, lightFrom, lightTo, subtitle = 'Last 24 hours' }: MetricCardProps) {
  return (
    <div className="group relative overflow-hidden rounded-2xl border border-slate-200 bg-white p-7 transition-all duration-300 hover:border-blue-300 hover:shadow-xl">
      <div
        className={`absolute inset-0 bg-gradient-to-br ${gradientFrom} ${gradientTo} opacity-0 transition-opacity duration-300 group-hover:opacity-5`}
      ></div>

      <div className="relative flex items-start justify-between">
        <div className="flex-1">
          <p className="text-xs font-bold uppercase tracking-widest text-slate-600">{label}</p>
          <p className="mt-3 bg-gradient-to-r from-slate-900 to-slate-700 bg-clip-text text-4xl font-bold text-transparent">
            {value}
          </p>
          <p className="mt-3 text-xs font-medium text-slate-400">{subtitle}</p>
        </div>
        <div
          className={`rounded-xl bg-gradient-to-br ${lightFrom} ${lightTo} p-3 text-5xl opacity-70 transition-all duration-300 group-hover:scale-110 group-hover:opacity-100`}
        >
          {icon}
        </div>
      </div>
    </div>
  );
}

function EmptyChartState({ message }: { message: string }) {
  return (
    <div className="flex h-[300px] items-center justify-center rounded-2xl border border-dashed border-slate-200 bg-slate-50/60">
      <p className="text-sm font-medium text-slate-500">{message}</p>
    </div>
  );
}
