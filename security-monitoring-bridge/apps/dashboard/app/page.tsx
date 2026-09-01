'use client';

import {
  useCallback,
  useEffect,
  useRef,
  useState,
  type FormEvent,
  type ReactNode,
} from 'react';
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
import {
  SecurityProgramModule,
  type SecurityProgramPayload,
} from '../components/security-program-module';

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

interface ErrorSummary {
  type: string;
  count: number;
  firstOccurrence: string;
  lastOccurrence: string;
  resolvedCount: number;
  latestMessage?: string;
  latestSeverity?: string;
  latestErrorType?: string;
  latestContext?: Record<string, unknown>;
  latestCustomData?: Record<string, unknown>;
  latestId?: string;
}

interface ErrorLog {
  id: string;
  message?: string;
  severity?: string;
  errorType?: string;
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

interface FilterState {
  search: string;
  severity: string;
  platform: string;
  environment: string;
  status: string;
  category: string;
  appSource: string;
  screen: string;
  operation: string;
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

const DEFAULT_FILTERS: FilterState = {
  search: '',
  severity: 'all',
  platform: 'all',
  environment: 'all',
  status: 'all',
  category: 'all',
  appSource: 'all',
  screen: 'all',
  operation: 'all',
};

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

function normalizeSecurityProgram(
  payload: unknown,
): SecurityProgramPayload | null {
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
              item?.status === 'completed' ||
              item?.status === 'in_progress' ||
              item?.status === 'manual' ||
              item?.status === 'not_verified'
                ? item.status
                : 'not_verified',
            done: Boolean(item?.done),
            manual: Boolean(item?.manual),
            updatedAt:
              typeof item?.updatedAt === 'string'
                ? item.updatedAt
                : new Date().toISOString(),
            evidence:
              typeof item?.evidence === 'string' ? item.evidence : undefined,
          }))
          .filter((item) => item.id && item.title)
      : [];

  return {
    updatedAt:
      typeof source.updatedAt === 'string'
        ? source.updatedAt
        : new Date().toISOString(),
    completedCount: Number(source.completedCount ?? 0),
    totalCount: Number(source.totalCount ?? items.length),
    manualVerifiedCount: Number(source.manualVerifiedCount ?? 0),
    pendingCount: Number(source.pendingCount ?? 0),
    items,
  };
}

function normalizeStats(payload: unknown): ErrorStats {
  const source = (
    payload &&
    typeof payload === 'object' &&
    'stats' in payload
      ? (payload as { stats?: Partial<ErrorStats> }).stats
      : payload
  ) as Partial<ErrorStats> | undefined;

  return {
    totalErrors: source?.totalErrors ?? 0,
    criticalErrors:
      source?.criticalErrors ??
      (source as { criticalCount?: number } | undefined)?.criticalCount ??
      0,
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
    : payload &&
          typeof payload === 'object' &&
          Array.isArray((payload as { data?: unknown[] }).data)
        ? (payload as { data: TimelineData[] }).data
        : [];

  return data
    .map((item) => ({
      time: String(item.time ?? ''),
      errors: Number(item.errors ?? 0),
    }))
    .filter((item) => item.time);
}

function normalizeTopErrors(payload: unknown): ErrorSummary[] {
  if (!Array.isArray(payload)) {
    return [];
  }

  return payload
    .map((item) => ({
      type: String(item.type ?? 'UnknownError'),
      count: Number(item.count ?? 0),
      firstOccurrence: String(
        item.firstOccurrence ?? item.lastOccurrence ?? new Date().toISOString(),
      ),
      lastOccurrence: String(item.lastOccurrence ?? new Date().toISOString()),
      resolvedCount: Number(item.resolvedCount ?? 0),
      latestMessage:
        typeof item.latestMessage === 'string'
          ? item.latestMessage
          : undefined,
      latestSeverity:
        typeof item.latestSeverity === 'string'
          ? item.latestSeverity
          : undefined,
      latestErrorType:
        typeof item.latestErrorType === 'string'
          ? item.latestErrorType
          : undefined,
      latestContext:
        item.latestContext && typeof item.latestContext === 'object'
          ? (item.latestContext as Record<string, unknown>)
          : undefined,
      latestCustomData:
        item.latestCustomData && typeof item.latestCustomData === 'object'
          ? (item.latestCustomData as Record<string, unknown>)
          : undefined,
      latestId:
        typeof item.latestId === 'string' ? item.latestId : undefined,
    }))
    .filter((item) => item.type);
}

function normalizeErrorLogs(payload: unknown): ErrorLog[] {
  if (!Array.isArray(payload)) {
    return [];
  }

  return payload
    .map((item) => ({
      id: String(item.id ?? ''),
      message: typeof item.message === 'string' ? item.message : undefined,
      severity: typeof item.severity === 'string' ? item.severity : undefined,
      errorType:
        typeof item.errorType === 'string' ? item.errorType : undefined,
      stackTrace:
        typeof item.stackTrace === 'string' ? item.stackTrace : undefined,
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
      context:
        item.context && typeof item.context === 'object'
          ? (item.context as Record<string, unknown>)
          : undefined,
      customData:
        item.customData && typeof item.customData === 'object'
          ? (item.customData as Record<string, unknown>)
          : undefined,
    }))
    .filter((item) => item.id);
}

function normalizeConnections(payload: unknown): ConnectionStatus[] {
  const data = Array.isArray(payload)
    ? payload
    : payload &&
          typeof payload === 'object' &&
          Array.isArray((payload as { connections?: unknown[] }).connections)
        ? (payload as { connections: ConnectionStatus[] }).connections
        : [];

  return data
    .map((item) => ({
      id: String(item.id ?? ''),
      name: String(item.name ?? 'Unknown service'),
      category: String(item.category ?? 'Service'),
      status:
        item.status === 'healthy' ||
        item.status === 'degraded' ||
        item.status === 'down' ||
        item.status === 'disabled'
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

function formatAbsoluteTime(value?: string | null): string {
  if (!value) {
    return 'Unknown time';
  }

  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return 'Unknown time';
  }

  return date.toLocaleString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  });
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
  return (
    PERIOD_OPTIONS.find((option) => option.value === period)?.label ||
    'Last 24 hours'
  );
}

function getTimelineGranularity(period: string): string {
  return (
    PERIOD_OPTIONS.find((option) => option.value === period)?.granularity ||
    'day'
  );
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

function getContextValue(
  source: Record<string, unknown> | undefined,
  keys: string[],
): string | undefined {
  if (!source) {
    return undefined;
  }

  for (const key of keys) {
    const value = source[key];
    if (typeof value === 'string' && value.trim()) {
      return value.trim();
    }
  }

  return undefined;
}

function getSourceApp(summary: ErrorSummary): string {
  return (
    getContextValue(summary.latestCustomData, ['appName', 'sourceApp']) ||
    getContextValue(summary.latestContext, ['appName', 'sourceApp']) ||
    (isVerificationSummary(summary) ? 'Homeowner app' : 'Unknown app')
  );
}

function getPlatformLabel(summary: ErrorSummary): string {
  return (
    getContextValue(summary.latestContext, ['platform']) ||
    'Unknown platform'
  );
}

function getEnvironmentLabel(summary: ErrorSummary): string {
  return (
    getContextValue(summary.latestContext, ['environment']) || 'Unknown env'
  );
}

function getVersionLabel(summary: ErrorSummary): string {
  const appVersion = getContextValue(summary.latestContext, ['appVersion']);
  const buildNumber = getContextValue(summary.latestContext, ['buildNumber']);

  if (appVersion && buildNumber) {
    return `${appVersion} (${buildNumber})`;
  }

  if (appVersion) {
    return appVersion;
  }

  if (buildNumber) {
    return `build ${buildNumber}`;
  }

  return 'Unknown version';
}

function getScreenLabel(summary: ErrorSummary): string {
  return (
    getContextValue(summary.latestCustomData, ['screen', 'screenName']) ||
    'Unknown screen'
  );
}

function getOperationLabel(summary: ErrorSummary): string {
  return (
    getContextValue(summary.latestCustomData, ['operation']) ||
    'Unknown operation'
  );
}

function getNormalizedSeverity(
  severity: string | undefined,
): 'critical' | 'high' | 'medium' | 'low' | 'info' {
  switch ((severity || '').toLowerCase()) {
    case 'critical':
      return 'critical';
    case 'high':
    case 'error':
      return 'high';
    case 'low':
      return 'low';
    case 'info':
      return 'info';
    default:
      return 'medium';
  }
}

function getSeverityStyles(severity: ReturnType<typeof getNormalizedSeverity>) {
  switch (severity) {
    case 'critical':
      return {
        badge: 'border-rose-300 bg-rose-100 text-rose-800',
        accent: 'from-rose-500 to-red-600',
        dot: 'bg-rose-600',
      };
    case 'high':
      return {
        badge: 'border-orange-300 bg-orange-100 text-orange-800',
        accent: 'from-orange-500 to-amber-600',
        dot: 'bg-orange-500',
      };
    case 'low':
      return {
        badge: 'border-emerald-300 bg-emerald-100 text-emerald-800',
        accent: 'from-emerald-500 to-green-600',
        dot: 'bg-emerald-500',
      };
    case 'info':
      return {
        badge: 'border-sky-300 bg-sky-100 text-sky-800',
        accent: 'from-sky-500 to-cyan-500',
        dot: 'bg-sky-500',
      };
    default:
      return {
        badge: 'border-violet-300 bg-violet-100 text-violet-800',
        accent: 'from-violet-500 to-indigo-500',
        dot: 'bg-violet-500',
      };
  }
}

function isVerificationSummary(summary: ErrorSummary): boolean {
  return (
    (summary.latestMessage || '') === 'Homeowner monitoring verification event' ||
    getOperationLabel(summary) === 'monitoring_verification'
  );
}

function getEventCategory(summary: ErrorSummary): string {
  if (isVerificationSummary(summary)) {
    return 'verification';
  }

  const type = (
    summary.latestErrorType ||
    summary.type ||
    ''
  ).toLowerCase();
  const operation = getOperationLabel(summary).toLowerCase();

  if (type.includes('crash') || type.includes('fatal')) {
    return 'crash';
  }

  if (type.includes('upload') || operation.includes('upload')) {
    return 'upload';
  }

  if (
    type.includes('api') ||
    type.includes('function') ||
    operation.includes('api')
  ) {
    return 'api';
  }

  if (type.includes('chat') || operation.includes('chat')) {
    return 'chat';
  }

  if (type.includes('firestore')) {
    return 'firestore';
  }

  return 'non-fatal';
}

function includesTruncationMarker(value: unknown): boolean {
  if (typeof value === 'string') {
    return value.includes('[TRUNCATED]');
  }

  if (Array.isArray(value)) {
    return value.some((item) => includesTruncationMarker(item));
  }

  if (value && typeof value === 'object') {
    return Object.values(value).some((item) => includesTruncationMarker(item));
  }

  return false;
}

function getStackTraceFromLogs(logs: ErrorLog[]): string | undefined {
  return logs.find((log) => log.stackTrace)?.stackTrace;
}

function getLatestOpenLog(logs: ErrorLog[]): ErrorLog | undefined {
  return logs.find((log) => !log.resolvedAt);
}

function getUniqueOptions(values: string[]): string[] {
  return Array.from(new Set(values.filter(Boolean))).sort((a, b) =>
    a.localeCompare(b),
  );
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
  errors: ErrorSummary[];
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
      <text x={0} y={34} textAnchor="middle" fill="#94a3b8" fontSize={11}>
        {dateLabel}
      </text>
    </g>
  );
}

export default function Dashboard() {
  const [stats, setStats] = useState<ErrorStats>(EMPTY_STATS);
  const [timeline, setTimeline] = useState<TimelineData[]>([]);
  const [topErrors, setTopErrors] = useState<ErrorSummary[]>([]);
  const [connections, setConnections] = useState<ConnectionStatus[]>([]);
  const [selectedErrorType, setSelectedErrorType] = useState<string | null>(
    null,
  );
  const [errorLogsByType, setErrorLogsByType] = useState<
    Record<string, ErrorLog[]>
  >({});
  const [loadingLogsType, setLoadingLogsType] = useState<string | null>(null);
  const [logsError, setLogsError] = useState<string | null>(null);
  const [securityProgram, setSecurityProgram] =
    useState<SecurityProgramPayload | null>(null);
  const [dashboardError, setDashboardError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [authChecked, setAuthChecked] = useState(false);
  const [isAuthenticated, setIsAuthenticated] = useState(false);
  const [sessionExpired, setSessionExpired] = useState(false);
  const [loginError, setLoginError] = useState<string | null>(null);
  const [resolvingErrorId, setResolvingErrorId] = useState<string | null>(null);
  const [selectedPeriod, setSelectedPeriod] = useState<string>('5d');
  const [filters, setFilters] = useState<FilterState>(DEFAULT_FILTERS);
  const [loginForm, setLoginForm] = useState<LoginFormState>({
    username: '',
    password: '',
  });
  const dashboardFetchInFlight = useRef(false);

  useEffect(() => {
    const checkSession = async () => {
      try {
        const response = await fetch('/api/monitoring/auth/session', {
          cache: 'no-store',
        });

        if (response.ok) {
          setIsAuthenticated(true);
          setSessionExpired(false);
        } else {
          const payload = await response.json().catch(() => null);
          setIsAuthenticated(false);
          setSessionExpired(Boolean(payload?.expired));
        }
      } catch {
        setIsAuthenticated(false);
        setSessionExpired(false);
      } finally {
        setAuthChecked(true);
      }
    };

    void checkSession();
  }, []);

  const resetDashboardState = useCallback(() => {
    setStats(EMPTY_STATS);
    setTimeline([]);
    setTopErrors([]);
    setConnections([]);
    setSecurityProgram(null);
    setDashboardError(null);
    setSelectedErrorType(null);
    setErrorLogsByType({});
    setLogsError(null);
    setFilters(DEFAULT_FILTERS);
  }, []);

  const handleUnauthorized = useCallback((expired = true) => {
    setIsAuthenticated(false);
    setSessionExpired(expired);
    setLoginError(
      expired ? 'Your dashboard session expired. Sign in again.' : null,
    );
    resetDashboardState();
  }, [resetDashboardState]);

  const fetchDashboardData = useCallback(async () => {
    if (dashboardFetchInFlight.current) {
      return;
    }

    dashboardFetchInFlight.current = true;

    try {
      setDashboardError(null);
      const baseUrl = getBaseUrl();
      const period = selectedPeriod;
      const granularity = getTimelineGranularity(period);
      const [
        statsRes,
        timelineRes,
        topErrorsRes,
        connectionsRes,
        securityProgramRes,
      ] = await Promise.all([
        fetch(`${baseUrl}/stats?period=${encodeURIComponent(period)}`),
        fetch(
          `${baseUrl}/errors/timeline?period=${encodeURIComponent(period)}&granularity=${encodeURIComponent(granularity)}`,
        ),
        fetch(
          `${baseUrl}/errors/trending?period=${encodeURIComponent(period)}&limit=50`,
        ),
        fetch(`${baseUrl}/connections`),
        fetch(`${baseUrl}/security-program`),
      ]);

      const responses = [
        statsRes,
        timelineRes,
        topErrorsRes,
        connectionsRes,
        securityProgramRes,
      ];

      if (responses.some((response) => response.status === 401)) {
        handleUnauthorized(true);
        return;
      }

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
        issues.push('event groups');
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
        setDashboardError(
          `Some dashboard data could not load: ${issues.join(', ')}.`,
        );
      }
    } catch (error) {
      console.error('Failed to fetch dashboard data:', error);
      setDashboardError(
        'Dashboard data is unavailable right now. Keeping the last loaded view visible.',
      );
    } finally {
      dashboardFetchInFlight.current = false;
      setLoading(false);
    }
  }, [handleUnauthorized, selectedPeriod]);

  useEffect(() => {
    if (!authChecked || !isAuthenticated) {
      return;
    }

    const initialRefresh = window.setTimeout(() => {
      void fetchDashboardData();
    }, 0);
    const refreshMs = selectedPeriod === '5y' ? 5 * 60 * 1000 : 30 * 1000;
    const interval = window.setInterval(() => {
      void fetchDashboardData();
    }, refreshMs);

    return () => {
      window.clearTimeout(initialRefresh);
      window.clearInterval(interval);
    };
  }, [authChecked, fetchDashboardData, isAuthenticated, selectedPeriod]);

  const handleLogin = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();

    try {
      const response = await fetch('/api/monitoring/auth/login', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          username: loginForm.username.trim(),
          password: loginForm.password,
        }),
      });

      const payload = await response.json().catch(() => null);

      if (!response.ok) {
        setLoginError(
          typeof payload?.message === 'string'
            ? payload.message
            : 'Invalid admin credentials.',
        );
        setSessionExpired(false);
        return;
      }

      setIsAuthenticated(true);
      setSessionExpired(false);
      setLoginError(null);
      setLoading(true);
    } catch {
      setLoginError('Unable to sign in right now.');
    }
  };

  const handleLogout = async () => {
    try {
      await fetch('/api/monitoring/auth/logout', {
        method: 'POST',
      });
    } finally {
      setIsAuthenticated(false);
      setSessionExpired(false);
      setLoginError(null);
      resetDashboardState();
    }
  };

  const loadErrorLogs = async (errorType: string) => {
    setLogsError(null);
    setLoadingLogsType(errorType);

    try {
      const response = await fetch(
        `${getBaseUrl()}/errors/logs?errorType=${encodeURIComponent(errorType)}&limit=20`,
      );

      if (response.status === 401) {
        handleUnauthorized(true);
        return;
      }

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
      setLogsError('Could not load event details right now.');
      setErrorLogsByType((current) => ({
        ...current,
        [errorType]: [],
      }));
    } finally {
      setLoadingLogsType(null);
    }
  };

  const toggleErrorRow = async (errorType: string) => {
    if (selectedErrorType === errorType) {
      setSelectedErrorType(null);
      return;
    }

    setSelectedErrorType(errorType);
    if (!errorLogsByType[errorType]) {
      await loadErrorLogs(errorType);
    }
  };

  const resolveError = async (errorId: string, errorType: string) => {
    try {
      setResolvingErrorId(errorId);
      const response = await fetch(
        `${getBaseUrl()}/errors/${encodeURIComponent(errorId)}/resolve`,
        {
          method: 'PATCH',
        },
      );

      if (response.status === 401) {
        handleUnauthorized(true);
        return;
      }

      if (!response.ok) {
        throw new Error(`Failed to resolve ${errorId}`);
      }

      setErrorLogsByType((current) => ({
        ...current,
        [errorType]: (current[errorType] || []).map((log) =>
          log.id === errorId
            ? { ...log, resolvedAt: new Date().toISOString() }
            : log,
        ),
      }));

      await fetchDashboardData();
    } catch (error) {
      console.error('Failed to resolve error:', error);
      setLogsError('Could not mark the event as resolved right now.');
    } finally {
      setResolvingErrorId(null);
    }
  };

  const sourceOptions = getUniqueOptions(topErrors.map((item) => getSourceApp(item)));
  const severityOptions = getUniqueOptions(
    topErrors.map((item) => getNormalizedSeverity(item.latestSeverity)),
  );
  const platformOptions = getUniqueOptions(
    topErrors.map((item) => getPlatformLabel(item)),
  );
  const environmentOptions = getUniqueOptions(
    topErrors.map((item) => getEnvironmentLabel(item)),
  );
  const categoryOptions = getUniqueOptions(
    topErrors.map((item) => getEventCategory(item)),
  );
  const screenOptions = getUniqueOptions(
    topErrors.map((item) => getScreenLabel(item)),
  );
  const operationOptions = getUniqueOptions(
    topErrors.map((item) => getOperationLabel(item)),
  );

  const filteredErrors = topErrors.filter((error) => {
    const message = (error.latestMessage || error.type || '').toLowerCase();
    const errorType = (error.latestErrorType || error.type || '').toLowerCase();
    const search = filters.search.trim().toLowerCase();
    const severity = getNormalizedSeverity(error.latestSeverity);
    const platform = getPlatformLabel(error);
    const environment = getEnvironmentLabel(error);
    const status =
      error.count > 0 && error.resolvedCount >= error.count ? 'resolved' : 'active';
    const category = getEventCategory(error);
    const appSource = getSourceApp(error);
    const screen = getScreenLabel(error);
    const operation = getOperationLabel(error);

    if (
      search &&
      !message.includes(search) &&
      !errorType.includes(search) &&
      !screen.toLowerCase().includes(search) &&
      !operation.toLowerCase().includes(search)
    ) {
      return false;
    }

    if (filters.severity !== 'all' && filters.severity !== severity) {
      return false;
    }
    if (filters.platform !== 'all' && filters.platform !== platform) {
      return false;
    }
    if (filters.environment !== 'all' && filters.environment !== environment) {
      return false;
    }
    if (filters.status !== 'all' && filters.status !== status) {
      return false;
    }
    if (filters.category !== 'all' && filters.category !== category) {
      return false;
    }
    if (filters.appSource !== 'all' && filters.appSource !== appSource) {
      return false;
    }
    if (filters.screen !== 'all' && filters.screen !== screen) {
      return false;
    }
    if (filters.operation !== 'all' && filters.operation !== operation) {
      return false;
    }

    return true;
  });

  if (!authChecked) {
    return (
      <div className="flex h-screen items-center justify-center bg-gradient-to-br from-blue-50 via-white to-indigo-50">
        <div className="flex flex-col items-center gap-4">
          <div className="relative h-16 w-16">
            <div className="absolute inset-0 rounded-full border-4 border-blue-200"></div>
            <div className="absolute inset-0 rounded-full border-4 border-transparent border-t-blue-600 animate-spin"></div>
          </div>
          <p className="text-sm font-medium text-slate-600">
            Loading dashboard...
          </p>
        </div>
      </div>
    );
  }

  if (!isAuthenticated) {
    return (
      <div className="min-h-screen bg-gradient-to-br from-slate-950 via-slate-900 to-sky-950 text-white">
        <div className="mx-auto flex min-h-screen max-w-7xl flex-col justify-center px-6 py-16 lg:flex-row lg:items-center lg:gap-16">
          <div className="max-w-xl">
            <p className="text-sm font-semibold uppercase tracking-[0.35em] text-sky-300">
              Get Estimates
            </p>
            <h1 className="mt-4 text-4xl font-black tracking-tight text-white sm:text-6xl">
              Secure Error Monitoring
            </h1>
            <p className="mt-6 text-lg leading-8 text-slate-300">
              Sign in to review application health, homeowner monitoring events,
              and sanitized event history.
            </p>
            <div className="mt-10 grid gap-4 sm:grid-cols-3">
              <div className="rounded-2xl border border-white/10 bg-white/5 p-4">
                <p className="text-xs uppercase tracking-[0.25em] text-slate-400">
                  Access
                </p>
                <p className="mt-2 text-sm font-semibold">Admin only</p>
              </div>
              <div className="rounded-2xl border border-white/10 bg-white/5 p-4">
                <p className="text-xs uppercase tracking-[0.25em] text-slate-400">
                  Data
                </p>
                <p className="mt-2 text-sm font-semibold">Sanitized event detail</p>
              </div>
              <div className="rounded-2xl border border-white/10 bg-white/5 p-4">
                <p className="text-xs uppercase tracking-[0.25em] text-slate-400">
                  Range
                </p>
                <p className="mt-2 text-sm font-semibold">5 days to 5 years</p>
              </div>
            </div>
          </div>

          <div className="mt-12 w-full max-w-md rounded-3xl border border-white/10 bg-white/10 p-8 shadow-2xl shadow-sky-950/30 backdrop-blur-xl lg:mt-0">
            <div className="mb-6">
              <p className="text-sm font-semibold uppercase tracking-[0.25em] text-sky-200">
                Login
              </p>
              <h2 className="mt-2 text-2xl font-bold text-white">
                Admin access
              </h2>
              <p className="mt-2 text-sm text-slate-300">
                Sign in with the server-side configured dashboard admin credentials.
              </p>
            </div>

            {sessionExpired ? (
              <div className="mb-4 rounded-2xl border border-amber-300/30 bg-amber-400/10 px-4 py-3 text-sm text-amber-100">
                Your secure dashboard session expired. Sign in again to
                continue.
              </div>
            ) : null}

            <form className="space-y-4" onSubmit={handleLogin}>
              <label className="block">
                <span className="mb-2 block text-sm font-medium text-slate-200">
                  Username
                </span>
                <input
                  value={loginForm.username}
                  onChange={(event) =>
                    setLoginForm((current) => ({
                      ...current,
                      username: event.target.value,
                    }))
                  }
                  className="w-full rounded-2xl border border-white/10 bg-slate-950/40 px-4 py-3 text-white outline-none ring-0 placeholder:text-slate-500 focus:border-sky-400"
                  autoComplete="username"
                />
              </label>

              <label className="block">
                <span className="mb-2 block text-sm font-medium text-slate-200">
                  Password
                </span>
                <input
                  type="password"
                  value={loginForm.password}
                  onChange={(event) =>
                    setLoginForm((current) => ({
                      ...current,
                      password: event.target.value,
                    }))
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
          <p className="text-sm font-medium text-slate-600">
            Loading dashboard...
          </p>
        </div>
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-50 via-white to-indigo-50">
      <header className="sticky top-0 z-40 border-b border-blue-100 bg-white/90 shadow-sm backdrop-blur-xl">
        <div className="mx-auto max-w-7xl px-6 py-6">
          <div className="flex flex-col gap-4 md:flex-row md:items-center md:justify-between">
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
                Homeowner event triage workspace • {getPeriodLabel(selectedPeriod)}
              </p>
            </div>
            <div className="flex flex-wrap items-center gap-3">
              <label className="flex items-center gap-2 rounded-2xl border border-slate-200 bg-white px-4 py-2 shadow-sm">
                <span className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">
                  Range
                </span>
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
            label="Total Events"
            value={stats.totalErrors}
            icon="📊"
            gradientFrom="from-blue-500"
            gradientTo="to-blue-600"
            lightFrom="from-blue-50"
            lightTo="to-blue-100"
            subtitle={getPeriodLabel(selectedPeriod)}
          />
          <MetricCard
            label="Critical Events"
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
                : `${getPeriodLabel(selectedPeriod)} • waiting for resolved events`
            }
          />
        </div>

        <div className="mb-10 grid grid-cols-1 gap-6 lg:grid-cols-2">
          <div className="rounded-2xl border border-slate-200 bg-white p-7 shadow-lg transition-shadow hover:shadow-xl">
            <div className="mb-6 flex items-center justify-between">
              <div>
                <h2 className="text-lg font-bold text-slate-900">
                  Event Timeline
                </h2>
                <p className="mt-1 text-xs text-slate-500">
                  {getPeriodLabel(selectedPeriod)}
                </p>
              </div>
              <div className="text-3xl">📈</div>
            </div>
            {timeline.length === 0 ? (
              <EmptyChartState message="No timeline data yet." />
            ) : (
              <ResponsiveContainer width="100%" height={300}>
                <AreaChart
                  data={timeline}
                  margin={{ top: 10, right: 30, left: 0, bottom: 0 }}
                >
                  <defs>
                    <linearGradient id="colorErrors" x1="0" y1="0" x2="0" y2="1">
                      <stop offset="5%" stopColor="#3b82f6" stopOpacity={0.3} />
                      <stop offset="95%" stopColor="#3b82f6" stopOpacity={0} />
                    </linearGradient>
                  </defs>
                  <CartesianGrid
                    strokeDasharray="3 3"
                    stroke="#e2e8f0"
                    vertical={false}
                  />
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
                <h2 className="text-lg font-bold text-slate-900">
                  Top Event Groups
                </h2>
                <p className="mt-1 text-xs text-slate-500">
                  By occurrence • {getPeriodLabel(selectedPeriod)}
                </p>
              </div>
              <div className="text-3xl">📊</div>
            </div>
            {topErrors.length === 0 ? (
              <EmptyChartState message="No grouped events available yet." />
            ) : (
              <ResponsiveContainer width="100%" height={300}>
                <BarChart
                  data={topErrors.slice(0, 5)}
                  margin={{ top: 10, right: 24, left: 0, bottom: 0 }}
                >
                  <CartesianGrid
                    strokeDasharray="3 3"
                    stroke="#e2e8f0"
                    vertical={false}
                  />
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
                      border: '2px solid #0f766e',
                      borderRadius: '12px',
                      boxShadow: '0 10px 25px rgba(0,0,0,0.1)',
                      padding: '12px 16px',
                    }}
                    cursor={{ fill: 'rgba(15, 118, 110, 0.08)' }}
                  />
                  <Bar dataKey="count" fill="#0f766e" radius={[12, 12, 0, 0]} maxBarSize={72} />
                </BarChart>
              </ResponsiveContainer>
            )}
          </div>
        </div>

        <section className="mb-10 rounded-3xl border border-slate-200 bg-white shadow-xl">
          <div className="border-b border-slate-200 bg-gradient-to-r from-slate-50 via-sky-50 to-cyan-50 px-6 py-6">
            <div className="flex flex-col gap-4 lg:flex-row lg:items-end lg:justify-between">
              <div>
                <p className="text-xs font-semibold uppercase tracking-[0.25em] text-sky-700">
                  Event Workspace
                </p>
                <h2 className="mt-2 text-2xl font-black text-slate-900">
                  Homeowner Event Triage
                </h2>
                <p className="mt-2 max-w-3xl text-sm text-slate-600">
                  Filters below apply client-side to the loaded grouped events
                  for the selected date range. Verification events are called out
                  separately so they do not look like production crashes.
                </p>
              </div>
              <div className="rounded-2xl border border-white/70 bg-white/80 px-4 py-3 text-sm text-slate-600 shadow-sm">
                <span className="font-semibold text-slate-900">
                  {filteredErrors.length}
                </span>{' '}
                visible event groups
              </div>
            </div>
          </div>

          <div className="border-b border-slate-200 px-6 py-5">
            <div className="grid grid-cols-1 gap-3 md:grid-cols-2 xl:grid-cols-5">
              <label className="block">
                <span className="mb-2 block text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">
                  Search
                </span>
                <input
                  value={filters.search}
                  onChange={(event) =>
                    setFilters((current) => ({
                      ...current,
                      search: event.target.value,
                    }))
                  }
                  placeholder="Message, screen, operation"
                  className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm text-slate-900 outline-none focus:border-sky-400"
                />
              </label>

              <FilterSelect
                label="Severity"
                value={filters.severity}
                options={severityOptions}
                onChange={(value) =>
                  setFilters((current) => ({ ...current, severity: value }))
                }
              />
              <FilterSelect
                label="Platform"
                value={filters.platform}
                options={platformOptions}
                onChange={(value) =>
                  setFilters((current) => ({ ...current, platform: value }))
                }
              />
              <FilterSelect
                label="Environment"
                value={filters.environment}
                options={environmentOptions}
                onChange={(value) =>
                  setFilters((current) => ({
                    ...current,
                    environment: value,
                  }))
                }
              />
              <FilterSelect
                label="Status"
                value={filters.status}
                options={['active', 'resolved']}
                onChange={(value) =>
                  setFilters((current) => ({ ...current, status: value }))
                }
              />
              <FilterSelect
                label="Category"
                value={filters.category}
                options={categoryOptions}
                onChange={(value) =>
                  setFilters((current) => ({ ...current, category: value }))
                }
              />
              <FilterSelect
                label="App Source"
                value={filters.appSource}
                options={sourceOptions}
                onChange={(value) =>
                  setFilters((current) => ({ ...current, appSource: value }))
                }
              />
              <FilterSelect
                label="Screen"
                value={filters.screen}
                options={screenOptions}
                onChange={(value) =>
                  setFilters((current) => ({ ...current, screen: value }))
                }
              />
              <FilterSelect
                label="Operation"
                value={filters.operation}
                options={operationOptions}
                onChange={(value) =>
                  setFilters((current) => ({ ...current, operation: value }))
                }
              />
              <div className="flex items-end">
                <button
                  type="button"
                  onClick={() => setFilters(DEFAULT_FILTERS)}
                  className="w-full rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3 text-sm font-semibold text-slate-700 transition-colors hover:border-sky-200 hover:bg-sky-50 hover:text-sky-700"
                >
                  Reset Filters
                </button>
              </div>
            </div>
          </div>

          <div className="px-6 py-6">
            {filteredErrors.length === 0 ? (
              <div className="rounded-3xl border border-dashed border-slate-300 bg-slate-50 px-6 py-16 text-center">
                <div className="mx-auto max-w-md">
                  <p className="text-4xl">🧭</p>
                  <h3 className="mt-4 text-lg font-bold text-slate-900">
                    No events match these filters
                  </h3>
                  <p className="mt-2 text-sm text-slate-600">
                    Try widening the date range or clearing a few filters to see
                    more homeowner events.
                  </p>
                </div>
              </div>
            ) : (
              <div className="space-y-4">
                {filteredErrors.map((error) => {
                  const isSelected = selectedErrorType === error.type;
                  const severity = getNormalizedSeverity(error.latestSeverity);
                  const severityStyles = getSeverityStyles(severity);
                  const isVerification = isVerificationSummary(error);
                  const category = getEventCategory(error);
                  const sourceApp = getSourceApp(error);
                  const platform = getPlatformLabel(error);
                  const version = getVersionLabel(error);
                  const environment = getEnvironmentLabel(error);
                  const screen = getScreenLabel(error);
                  const operation = getOperationLabel(error);
                  const status =
                    error.count > 0 && error.resolvedCount >= error.count
                      ? 'resolved'
                      : 'active';
                  const logs = errorLogsByType[error.type] || [];
                  const hasTruncatedPayload =
                    includesTruncationMarker(error.latestMessage) ||
                    includesTruncationMarker(error.latestContext) ||
                    includesTruncationMarker(error.latestCustomData) ||
                    logs.some(
                      (log) =>
                        includesTruncationMarker(log.message) ||
                        includesTruncationMarker(log.stackTrace) ||
                        includesTruncationMarker(log.context) ||
                        includesTruncationMarker(log.customData),
                    );

                  return (
                    <div
                      key={error.type}
                      className="overflow-hidden rounded-3xl border border-slate-200 bg-white shadow-sm"
                    >
                      <button
                        type="button"
                        onClick={() => void toggleErrorRow(error.type)}
                        className="block w-full text-left"
                      >
                        <div className="p-5 sm:p-6">
                          <div className="flex flex-col gap-5 xl:flex-row xl:items-start xl:justify-between">
                            <div className="min-w-0 flex-1">
                              <div className="flex flex-wrap items-center gap-2">
                                <span
                                  className={`inline-flex items-center gap-2 rounded-full border px-3 py-1 text-xs font-bold uppercase tracking-[0.18em] ${severityStyles.badge}`}
                                >
                                  <span
                                    className={`h-2.5 w-2.5 rounded-full ${severityStyles.dot}`}
                                  ></span>
                                  {severity}
                                </span>
                                <StatusBadge status={status} />
                                <CategoryBadge category={category} />
                                {isVerification ? (
                                  <>
                                    <InfoBadge label="Verification" />
                                    <InfoBadge label="Test" />
                                    <InfoBadge label="Non-fatal" />
                                  </>
                                ) : null}
                                {hasTruncatedPayload ? (
                                  <InfoBadge label="Truncated payload" />
                                ) : null}
                              </div>

                              <h3 className="mt-4 break-words text-xl font-black text-slate-900">
                                {error.latestMessage || error.type || 'Unknown event'}
                              </h3>
                              <p className="mt-2 text-sm text-slate-500">
                                {error.latestErrorType || error.type || 'Unknown type'}
                              </p>

                              <div className="mt-4 flex flex-wrap gap-2">
                                <MetaChip label="App" value={sourceApp} />
                                <MetaChip label="Platform" value={platform} />
                                <MetaChip label="Version" value={version} />
                                <MetaChip label="Env" value={environment} />
                                <MetaChip label="Screen" value={screen} />
                                <MetaChip label="Operation" value={operation} />
                              </div>
                            </div>

                            <div className="grid min-w-full grid-cols-2 gap-3 sm:min-w-[320px] xl:min-w-[340px]">
                              <SummaryStat
                                label="Last Seen"
                                value={formatTimestamp(error.lastOccurrence)}
                                helper={formatAbsoluteTime(error.lastOccurrence)}
                              />
                              <SummaryStat
                                label="First Seen"
                                value={formatTimestamp(error.firstOccurrence)}
                                helper={formatAbsoluteTime(error.firstOccurrence)}
                              />
                              <SummaryStat
                                label="Occurrences"
                                value={String(error.count)}
                                helper={`${error.resolvedCount} resolved`}
                              />
                              <SummaryStat
                                label="Detail"
                                value={isSelected ? 'Open' : 'Expand'}
                                helper={isSelected ? 'Hide detail' : 'Show detail'}
                              />
                            </div>
                          </div>
                        </div>
                      </button>

                      {isSelected ? (
                        <div className="border-t border-slate-200 bg-slate-50/80 px-5 py-5 sm:px-6">
                          <div className="mb-5 flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
                            <div>
                              <h4 className="text-lg font-bold text-slate-900">
                                Event Detail
                              </h4>
                              <p className="mt-1 text-sm text-slate-500">
                                Sanitized detail, occurrence history, and context
                                for this event group.
                              </p>
                            </div>
                            {(() => {
                              const latestOpenLog = getLatestOpenLog(logs);
                              if (!latestOpenLog) {
                                return (
                                  <span className="rounded-full border border-emerald-200 bg-emerald-50 px-4 py-2 text-sm font-semibold text-emerald-700">
                                    All loaded occurrences resolved
                                  </span>
                                );
                              }

                              return (
                                <button
                                  type="button"
                                  disabled={resolvingErrorId === latestOpenLog.id}
                                  onClick={() =>
                                    void resolveError(latestOpenLog.id, error.type)
                                  }
                                  className="rounded-full border border-emerald-200 bg-emerald-50 px-4 py-2 text-sm font-semibold text-emerald-700 transition-colors hover:border-emerald-300 hover:bg-emerald-100 disabled:cursor-not-allowed disabled:opacity-60"
                                >
                                  {resolvingErrorId === latestOpenLog.id
                                    ? 'Resolving latest occurrence...'
                                    : 'Mark latest occurrence resolved'}
                                </button>
                              );
                            })()}
                          </div>

                          <div className="grid grid-cols-1 gap-6 xl:grid-cols-[1.5fr,1fr]">
                            <div className="space-y-6">
                              <DetailSection title="Summary">
                                <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-3">
                                  <DetailFact
                                    label="Message"
                                    value={error.latestMessage || 'Unknown event'}
                                  />
                                  <DetailFact label="Severity" value={severity} />
                                  <DetailFact
                                    label="Type"
                                    value={
                                      error.latestErrorType ||
                                      error.type ||
                                      'Unknown type'
                                    }
                                  />
                                  <DetailFact label="App" value={sourceApp} />
                                  <DetailFact label="Platform" value={platform} />
                                  <DetailFact label="Version" value={version} />
                                  <DetailFact
                                    label="Environment"
                                    value={environment}
                                  />
                                  <DetailFact label="Screen" value={screen} />
                                  <DetailFact
                                    label="Operation"
                                    value={operation}
                                  />
                                  <DetailFact
                                    label="First Seen"
                                    value={formatAbsoluteTime(error.firstOccurrence)}
                                  />
                                  <DetailFact
                                    label="Last Seen"
                                    value={formatAbsoluteTime(error.lastOccurrence)}
                                  />
                                  <DetailFact
                                    label="Occurrences"
                                    value={String(error.count)}
                                  />
                                  <DetailFact
                                    label="Internal ID"
                                    value={error.latestId || 'Unknown ID'}
                                  />
                                  <DetailFact
                                    label="Status"
                                    value={status}
                                  />
                                </div>
                              </DetailSection>

                              <DetailSection title="Occurrence History">
                                {loadingLogsType === error.type ? (
                                  <p className="text-sm text-slate-500">
                                    Loading occurrence history...
                                  </p>
                                ) : logsError ? (
                                  <p className="text-sm text-rose-600">
                                    {logsError}
                                  </p>
                                ) : logs.length === 0 ? (
                                  <p className="text-sm text-slate-500">
                                    No recent occurrences are available for this
                                    event group yet.
                                  </p>
                                ) : (
                                  <div className="space-y-3">
                                    {logs.map((log) => (
                                      <div
                                        key={log.id}
                                        className="rounded-2xl border border-slate-200 bg-white p-4"
                                      >
                                        <div className="flex flex-wrap items-center gap-2">
                                          <span
                                            className={`rounded-full border px-2.5 py-1 text-xs font-bold uppercase tracking-[0.18em] ${
                                              getSeverityStyles(
                                                getNormalizedSeverity(log.severity),
                                              ).badge
                                            }`}
                                          >
                                            {getNormalizedSeverity(log.severity)}
                                          </span>
                                          <StatusBadge
                                            status={log.resolvedAt ? 'resolved' : 'active'}
                                          />
                                          {includesTruncationMarker(log.message) ||
                                          includesTruncationMarker(log.stackTrace) ||
                                          includesTruncationMarker(log.context) ||
                                          includesTruncationMarker(log.customData) ? (
                                            <InfoBadge label="Truncated payload" />
                                          ) : null}
                                        </div>
                                        <p className="mt-3 text-sm font-semibold text-slate-900">
                                          {log.message || 'Unknown event message'}
                                        </p>
                                        <div className="mt-2 grid grid-cols-1 gap-2 text-xs text-slate-500 sm:grid-cols-2">
                                          <span>Seen {formatAbsoluteTime(log.createdAt)}</span>
                                          <span>
                                            {log.resolvedAt
                                              ? `Resolved ${formatAbsoluteTime(log.resolvedAt)}`
                                              : 'Still active'}
                                          </span>
                                          <span>ID: {log.id}</span>
                                          <span>
                                            Type: {log.errorType || error.type}
                                          </span>
                                        </div>
                                      </div>
                                    ))}
                                  </div>
                                )}
                              </DetailSection>

                              <DetailSection title="Stack Trace">
                                {getStackTraceFromLogs(logs) ? (
                                  <pre className="overflow-x-auto rounded-2xl bg-slate-950 p-4 text-xs leading-6 text-slate-100">
                                    {getStackTraceFromLogs(logs)}
                                  </pre>
                                ) : (
                                  <p className="text-sm text-slate-500">
                                    No stack trace was stored for this event
                                    group.
                                  </p>
                                )}
                              </DetailSection>
                            </div>

                            <div className="space-y-6">
                              <DetailSection title="Sanitized Context">
                                <KeyValueGrid
                                  data={error.latestContext}
                                  emptyLabel="No context fields were stored."
                                />
                              </DetailSection>

                              <DetailSection title="Sanitized Metadata">
                                <KeyValueGrid
                                  data={error.latestCustomData}
                                  emptyLabel="No custom metadata was stored."
                                />
                              </DetailSection>

                              <DetailSection title="Breadcrumbs">
                                <BreadcrumbList
                                  value={
                                    Array.isArray(error.latestCustomData?.breadcrumbs)
                                      ? error.latestCustomData?.breadcrumbs
                                      : Array.isArray(error.latestContext?.breadcrumbs)
                                        ? error.latestContext?.breadcrumbs
                                        : undefined
                                  }
                                />
                              </DetailSection>
                            </div>
                          </div>
                        </div>
                      ) : null}
                    </div>
                  );
                })}
              </div>
            )}
          </div>
        </section>

        <div className="mb-10 overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-lg transition-shadow hover:shadow-xl">
          <div className="border-b border-slate-200 bg-gradient-to-r from-slate-50 to-cyan-50 px-8 py-6">
            <div className="flex flex-col gap-2 md:flex-row md:items-end md:justify-between">
              <div>
                <h2 className="text-lg font-bold text-slate-900">
                  Connection Status
                </h2>
                <p className="mt-1 text-xs text-slate-500">
                  {connections.length} monitored services and application links
                </p>
              </div>
              <div className="flex gap-3 text-xs font-semibold">
                <span className="rounded-full border border-emerald-200 bg-emerald-50 px-3 py-1 text-emerald-700">
                  {connections.filter((item) => item.status === 'healthy').length}{' '}
                  healthy
                </span>
                <span className="rounded-full border border-amber-200 bg-amber-50 px-3 py-1 text-amber-700">
                  {connections.filter((item) => item.status === 'degraded').length}{' '}
                  degraded
                </span>
                <span className="rounded-full border border-slate-200 bg-slate-50 px-3 py-1 text-slate-600">
                  {connections.filter((item) => item.status === 'disabled').length}{' '}
                  disabled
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
                      <p className="text-sm font-medium text-slate-500">
                        No connection status available yet.
                      </p>
                    </td>
                  </tr>
                ) : (
                  connections.map((connection) => (
                    <tr key={connection.id} className="hover:bg-slate-50/70">
                      <td className="whitespace-nowrap px-8 py-4">
                        <div className="flex flex-col">
                          <span className="text-sm font-semibold text-slate-900">
                            {connection.name}
                          </span>
                          <span className="text-xs text-slate-400">
                            {connection.id}
                          </span>
                        </div>
                      </td>
                      <td className="whitespace-nowrap px-8 py-4 text-sm font-medium text-slate-600">
                        {connection.category}
                      </td>
                      <td className="whitespace-nowrap px-8 py-4">
                        <span
                          className={`inline-flex items-center rounded-full border px-3 py-1 text-xs font-bold uppercase tracking-wider ${getStatusTone(
                            connection.status,
                          )}`}
                        >
                          {connection.status}
                        </span>
                      </td>
                      <td className="whitespace-nowrap px-8 py-4 text-sm font-medium text-slate-600">
                        {typeof connection.latencyMs === 'number'
                          ? `${connection.latencyMs}ms`
                          : 'n/a'}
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

        <div className="mb-10 rounded-2xl border border-blue-200 bg-gradient-to-r from-blue-50 to-indigo-50 p-8 shadow-lg">
          <div>
            <div className="mb-8">
              <h3 className="mb-2 text-lg font-bold text-slate-900">
                🔐 Security & Compliance
              </h3>
              <p className="text-sm text-slate-600">
                Enterprise-grade security with continuous improvements
              </p>
            </div>

            <div className="mb-8">
              <h4 className="mb-4 text-sm font-semibold text-slate-900">
                ✅ Built-In Security Features
              </h4>
              <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-5">
                <SecurityFeatureCard
                  icon="🔐"
                  title="Request Auth"
                  lineOne="HMAC-SHA256"
                  lineTwo="Firebase Tokens"
                  border="border-blue-200"
                />
                <SecurityFeatureCard
                  icon="📱"
                  title="Device Integrity"
                  lineOne="Jailbreak Detection"
                  lineTwo="Root Detection"
                  border="border-purple-200"
                />
                <SecurityFeatureCard
                  icon="🌐"
                  title="Network Security"
                  lineOne="HTTPS + TLS"
                  lineTwo="Rate Limiting"
                  border="border-green-200"
                />
                <SecurityFeatureCard
                  icon="🛡️"
                  title="Data Protection"
                  lineOne="Encryption at Rest"
                  lineTwo="PII Redaction"
                  border="border-orange-200"
                />
                <SecurityFeatureCard
                  icon="📊"
                  title="Monitoring"
                  lineOne="Audit Logging"
                  lineTwo="Real-time Alerts"
                  border="border-red-200"
                />
              </div>
            </div>

            <SecurityProgramModule program={securityProgram} />

            <div className="border-t border-blue-200 pt-6">
              <div className="grid grid-cols-2 gap-4 text-center md:grid-cols-4">
                <div>
                  <p className="text-2xl font-bold text-emerald-600">
                    {securityProgram
                      ? `${securityProgram.completedCount}/${securityProgram.totalCount}`
                      : '0/0'}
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

        <footer className="mt-4 border-t border-slate-200 bg-white px-8 py-6">
          <div className="flex flex-col items-center justify-between gap-2 text-xs text-slate-500 md:flex-row">
            <span>
              © {new Date().getFullYear()} Get Estimates — Error Monitoring
              System
            </span>
            <div className="flex gap-4">
              <a href="/privacy" className="hover:text-blue-600 hover:underline">
                Privacy Policy
              </a>
              <a
                href={`${getPublicBackendUrl()}/health`}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-emerald-600 hover:underline"
              >
                API Health
              </a>
            </div>
          </div>
        </footer>
      </main>
    </div>
  );
}

function MetricCard({
  label,
  value,
  icon,
  gradientFrom,
  gradientTo,
  lightFrom,
  lightTo,
  subtitle = 'Last 24 hours',
}: {
  label: string;
  value: number | string;
  icon: string;
  gradientFrom: string;
  gradientTo: string;
  lightFrom: string;
  lightTo: string;
  subtitle?: string;
}) {
  return (
    <div className="group relative overflow-hidden rounded-2xl border border-slate-200 bg-white p-7 transition-all duration-300 hover:border-blue-300 hover:shadow-xl">
      <div
        className={`absolute inset-0 bg-gradient-to-br ${gradientFrom} ${gradientTo} opacity-0 transition-opacity duration-300 group-hover:opacity-5`}
      ></div>

      <div className="relative flex items-start justify-between">
        <div className="flex-1">
          <p className="text-xs font-bold uppercase tracking-widest text-slate-600">
            {label}
          </p>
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

function FilterSelect({
  label,
  value,
  options,
  onChange,
}: {
  label: string;
  value: string;
  options: string[];
  onChange: (value: string) => void;
}) {
  return (
    <label className="block">
      <span className="mb-2 block text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">
        {label}
      </span>
      <select
        value={value}
        onChange={(event) => onChange(event.target.value)}
        className="w-full rounded-2xl border border-slate-200 bg-white px-4 py-3 text-sm text-slate-900 outline-none focus:border-sky-400"
      >
        <option value="all">All</option>
        {options.map((option) => (
          <option key={option} value={option}>
            {option}
          </option>
        ))}
      </select>
    </label>
  );
}

function StatusBadge({ status }: { status: 'active' | 'resolved' }) {
  return (
    <span
      className={`inline-flex items-center rounded-full border px-3 py-1 text-xs font-bold uppercase tracking-[0.18em] ${
        status === 'resolved'
          ? 'border-emerald-200 bg-emerald-50 text-emerald-700'
          : 'border-amber-200 bg-amber-50 text-amber-700'
      }`}
    >
      {status}
    </span>
  );
}

function CategoryBadge({ category }: { category: string }) {
  const tone =
    category === 'verification'
      ? 'border-sky-200 bg-sky-50 text-sky-700'
      : category === 'crash'
        ? 'border-rose-200 bg-rose-50 text-rose-700'
        : category === 'api'
          ? 'border-indigo-200 bg-indigo-50 text-indigo-700'
          : category === 'upload'
            ? 'border-amber-200 bg-amber-50 text-amber-700'
            : 'border-slate-200 bg-slate-50 text-slate-700';

  return (
    <span
      className={`inline-flex items-center rounded-full border px-3 py-1 text-xs font-bold uppercase tracking-[0.18em] ${tone}`}
    >
      {category}
    </span>
  );
}

function InfoBadge({ label }: { label: string }) {
  return (
    <span className="inline-flex items-center rounded-full border border-sky-200 bg-sky-50 px-3 py-1 text-xs font-bold uppercase tracking-[0.18em] text-sky-700">
      {label}
    </span>
  );
}

function MetaChip({ label, value }: { label: string; value: string }) {
  return (
    <span className="inline-flex items-center gap-2 rounded-full border border-slate-200 bg-slate-50 px-3 py-1.5 text-xs text-slate-700">
      <span className="font-semibold uppercase tracking-[0.14em] text-slate-500">
        {label}
      </span>
      <span className="font-semibold text-slate-900">{value}</span>
    </span>
  );
}

function SummaryStat({
  label,
  value,
  helper,
}: {
  label: string;
  value: string;
  helper: string;
}) {
  return (
    <div className="rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3">
      <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-slate-500">
        {label}
      </p>
      <p className="mt-2 text-sm font-bold text-slate-900">{value}</p>
      <p className="mt-1 text-xs text-slate-500">{helper}</p>
    </div>
  );
}

function DetailSection({
  title,
  children,
}: {
  title: string;
  children: ReactNode;
}) {
  return (
    <section className="rounded-3xl border border-slate-200 bg-white p-5 shadow-sm">
      <h5 className="text-sm font-bold uppercase tracking-[0.18em] text-slate-600">
        {title}
      </h5>
      <div className="mt-4">{children}</div>
    </section>
  );
}

function DetailFact({ label, value }: { label: string; value: string }) {
  return (
    <div className="rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3">
      <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-slate-500">
        {label}
      </p>
      <p className="mt-2 break-words text-sm font-semibold text-slate-900">
        {value}
      </p>
    </div>
  );
}

function renderMetadataValue(value: unknown): string {
  if (typeof value === 'string') {
    return value;
  }
  if (
    typeof value === 'number' ||
    typeof value === 'boolean' ||
    value === null
  ) {
    return String(value);
  }
  if (Array.isArray(value)) {
    return value.length === 0
      ? '[]'
      : value.map((item) => renderMetadataValue(item)).join(', ');
  }
  if (value && typeof value === 'object') {
    return Object.entries(value as Record<string, unknown>)
      .map(([key, nested]) => `${key}: ${renderMetadataValue(nested)}`)
      .join(' • ');
  }
  return 'Unknown';
}

function KeyValueGrid({
  data,
  emptyLabel,
}: {
  data?: Record<string, unknown>;
  emptyLabel: string;
}) {
  if (!data || Object.keys(data).length === 0) {
    return <p className="text-sm text-slate-500">{emptyLabel}</p>;
  }

  return (
    <div className="space-y-3">
      {Object.entries(data).map(([key, value]) => (
        <div
          key={key}
          className="rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3"
        >
          <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-slate-500">
            {key}
          </p>
          <p className="mt-2 break-words text-sm text-slate-900">
            {renderMetadataValue(value)}
          </p>
        </div>
      ))}
    </div>
  );
}

function BreadcrumbList({ value }: { value?: unknown[] }) {
  if (!Array.isArray(value) || value.length === 0) {
    return (
      <p className="text-sm text-slate-500">
        No breadcrumb trail was stored for this event.
      </p>
    );
  }

  return (
    <div className="space-y-3">
      {value.slice(0, 10).map((item, index) => (
        <div
          key={`${index}-${renderMetadataValue(item)}`}
          className="rounded-2xl border border-slate-200 bg-slate-50 px-4 py-3"
        >
          <p className="text-[11px] font-semibold uppercase tracking-[0.2em] text-slate-500">
            Breadcrumb {index + 1}
          </p>
          <p className="mt-2 break-words text-sm text-slate-900">
            {renderMetadataValue(item)}
          </p>
        </div>
      ))}
    </div>
  );
}

function SecurityFeatureCard({
  icon,
  title,
  lineOne,
  lineTwo,
  border,
}: {
  icon: string;
  title: string;
  lineOne: string;
  lineTwo: string;
  border: string;
}) {
  return (
    <div
      className={`flex flex-col items-center rounded-xl border ${border} bg-white p-4 transition-shadow hover:shadow-md`}
    >
      <div className="mb-2 text-3xl">{icon}</div>
      <h4 className="text-center text-sm font-semibold text-slate-900">
        {title}
      </h4>
      <p className="mt-1 text-center text-xs text-slate-600">{lineOne}</p>
      <p className="text-center text-xs text-slate-600">{lineTwo}</p>
    </div>
  );
}
