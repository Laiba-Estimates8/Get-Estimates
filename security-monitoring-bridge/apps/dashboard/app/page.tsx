'use client';

import { useEffect, useState } from 'react';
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

interface ErrorStats {
  totalErrors: number;
  criticalErrors: number;
  highErrors: number;
  avgResolutionTime: number;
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
}

interface ErrorLog {
  id: string;
  message?: string;
  severity?: string;
  stackTrace?: string;
  createdAt?: string | null;
  context?: Record<string, unknown>;
  customData?: Record<string, unknown>;
}

const EMPTY_STATS: ErrorStats = {
  totalErrors: 0,
  criticalErrors: 0,
  highErrors: 0,
  avgResolutionTime: 0,
  affectedUsers: 0,
  crashRate: 0,
};

function getBaseUrl(): string {
  return process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8080';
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
    context: item.context && typeof item.context === 'object' ? item.context as Record<string, unknown> : undefined,
    customData:
      item.customData && typeof item.customData === 'object'
        ? item.customData as Record<string, unknown>
        : undefined,
  })).filter((item) => item.id);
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

export default function Dashboard() {
  const [stats, setStats] = useState<ErrorStats>(EMPTY_STATS);
  const [timeline, setTimeline] = useState<TimelineData[]>([]);
  const [topErrors, setTopErrors] = useState<TopError[]>([]);
  const [expandedErrorType, setExpandedErrorType] = useState<string | null>(null);
  const [errorLogsByType, setErrorLogsByType] = useState<Record<string, ErrorLog[]>>({});
  const [loadingLogsType, setLoadingLogsType] = useState<string | null>(null);
  const [logsError, setLogsError] = useState<string | null>(null);
  const [dashboardError, setDashboardError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    fetchDashboardData();
    const interval = setInterval(fetchDashboardData, 30000);
    return () => clearInterval(interval);
  }, []);

  const fetchDashboardData = async () => {
    try {
      setDashboardError(null);
      const baseUrl = getBaseUrl();
      const [statsRes, timelineRes, topErrorsRes] = await Promise.all([
        fetch(`${baseUrl}/api/v1/dashboard/stats`),
        fetch(`${baseUrl}/api/v1/dashboard/errors/timeline?granularity=hour`),
        fetch(`${baseUrl}/api/v1/dashboard/errors/trending`),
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

      if (issues.length > 0) {
        setDashboardError(`Some dashboard data could not load: ${issues.join(', ')}.`);
      }
    } catch (error) {
      console.error('Failed to fetch dashboard data:', error);
      setStats(EMPTY_STATS);
      setTimeline([]);
      setTopErrors([]);
      setDashboardError('Dashboard data is unavailable right now. Showing cached empty state.');
    } finally {
      setLoading(false);
    }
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
        `${getBaseUrl()}/api/v1/dashboard/errors/logs?errorType=${encodeURIComponent(errorType)}&limit=5`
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
              <p className="mt-1 text-sm text-slate-500">Real-time error tracking & analytics</p>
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
          />
          <MetricCard
            label="Critical Errors"
            value={stats.criticalErrors}
            icon="⚠️"
            gradientFrom="from-red-500"
            gradientTo="to-rose-600"
            lightFrom="from-red-50"
            lightTo="to-rose-100"
          />
          <MetricCard
            label="Crash Rate"
            value={`${stats.crashRate.toFixed(2)}%`}
            icon="💥"
            gradientFrom="from-orange-500"
            gradientTo="to-red-600"
            lightFrom="from-orange-50"
            lightTo="to-red-100"
          />
          <MetricCard
            label="Affected Users"
            value={stats.affectedUsers}
            icon="👥"
            gradientFrom="from-purple-500"
            gradientTo="to-pink-600"
            lightFrom="from-purple-50"
            lightTo="to-pink-100"
          />
          <MetricCard
            label="High Severity"
            value={stats.highErrors}
            icon="🔴"
            gradientFrom="from-rose-500"
            gradientTo="to-red-600"
            lightFrom="from-rose-50"
            lightTo="to-red-100"
          />
          <MetricCard
            label="Avg Resolution Time"
            value={`${stats.avgResolutionTime}h`}
            icon="⏱️"
            gradientFrom="from-teal-500"
            gradientTo="to-emerald-600"
            lightFrom="from-teal-50"
            lightTo="to-emerald-100"
          />
        </div>

        <div className="mb-10 grid grid-cols-1 gap-6 lg:grid-cols-2">
          <div className="rounded-2xl border border-slate-200 bg-white p-7 shadow-lg transition-shadow hover:shadow-xl">
            <div className="mb-6 flex items-center justify-between">
              <div>
                <h2 className="text-lg font-bold text-slate-900">Error Timeline</h2>
                <p className="mt-1 text-xs text-slate-500">Last 24 hours</p>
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
                <p className="mt-1 text-xs text-slate-500">By occurrence</p>
              </div>
              <div className="text-3xl">📊</div>
            </div>
            {topErrors.length === 0 ? (
              <EmptyChartState message="No error groups available yet." />
            ) : (
              <ResponsiveContainer width="100%" height={300}>
                <BarChart data={topErrors.slice(0, 5)} margin={{ top: 10, right: 30, left: 0, bottom: 50 }}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#e2e8f0" vertical={false} />
                  <XAxis
                    dataKey="type"
                    angle={-45}
                    textAnchor="end"
                    height={100}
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
                  <Bar dataKey="count" fill="#ef4444" radius={[12, 12, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            )}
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

            {/* Planned Security Enhancements */}
            <div className="mb-8 rounded-xl border border-amber-200 bg-amber-50 p-6">
              <h4 className="mb-4 flex items-center gap-2 text-sm font-semibold text-slate-900">
                <span>🚀 Planned Security Enhancements</span>
                <span className="rounded-full bg-amber-200 px-2 py-1 text-xs font-bold text-amber-900">Phase 1-4</span>
              </h4>

              <div className="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">
                {/* Phase 1 */}
                <div className="rounded-lg border border-emerald-300 bg-white p-4">
                  <h5 className="mb-3 flex items-center gap-1 text-xs font-bold text-emerald-900">
                    <span>⚡ Phase 1: This Week</span>
                    <span className="ml-auto rounded-full bg-emerald-100 px-1.5 py-0.5 text-[10px] font-bold text-emerald-700">4/5 done</span>
                  </h5>
                  <ul className="space-y-2 text-xs text-slate-600">
                    <li className="flex items-center gap-2 text-slate-400">
                      <span className="text-base">☐</span> CloudFlare DDoS Protection
                      <span className="ml-auto text-[10px] text-amber-600">manual</span>
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> API Key Rotation Script
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> Google Secret Manager Script
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> Firestore Backup Script
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> Privacy Policy Page
                    </li>
                  </ul>
                </div>

                {/* Phase 2 */}
                <div className="rounded-lg border border-emerald-300 bg-white p-4">
                  <h5 className="mb-3 flex items-center gap-1 text-xs font-bold text-emerald-900">
                    <span>📅 Phase 2: Next 2 Weeks</span>
                    <span className="ml-auto rounded-full bg-emerald-100 px-1.5 py-0.5 text-[10px] font-bold text-emerald-700">5/5 done</span>
                  </h5>
                  <ul className="space-y-2 text-xs text-slate-600">
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> WAF Rules Template
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> PII Redaction (backend + SDK)
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> Rate Limit Tuning
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> Security Event Monitoring
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> Mobile App Security Audit
                    </li>
                  </ul>
                </div>

                {/* Phase 3 & 4 */}
                <div className="rounded-lg border border-cyan-300 bg-white p-4">
                  <h5 className="mb-3 flex items-center gap-1 text-xs font-bold text-cyan-900">
                    <span>🔮 Phase 3-4: Ongoing</span>
                    <span className="ml-auto rounded-full bg-cyan-100 px-1.5 py-0.5 text-[10px] font-bold text-cyan-700">1/5 done</span>
                  </h5>
                  <ul className="space-y-2 text-xs text-slate-600">
                    <li className="flex items-center gap-2 text-slate-400">
                      <span className="text-base">☐</span> Penetration Testing
                    </li>
                    <li className="flex items-center gap-2 text-slate-400">
                      <span className="text-base">☐</span> GDPR/CCPA Compliance
                    </li>
                    <li className="flex items-center gap-2 text-emerald-700 font-medium">
                      <span className="text-base">✅</span> Incident Response Plan
                    </li>
                    <li className="flex items-center gap-2 text-slate-400">
                      <span className="text-base">☐</span> Disaster Recovery Testing
                    </li>
                    <li className="flex items-center gap-2 text-slate-400">
                      <span className="text-base">☐</span> Annual Audits Cadence
                    </li>
                  </ul>
                </div>
              </div>
            </div>

            {/* Footer Stats */}
            <div className="border-t border-blue-200 pt-6">
              <div className="grid grid-cols-3 gap-4 text-center md:grid-cols-4">
                <div>
                  <p className="text-2xl font-bold text-emerald-600">10/15</p>
                  <p className="text-xs text-slate-600">Measures Implemented</p>
                </div>
                <div>
                  <p className="text-2xl font-bold text-blue-600">✅</p>
                  <p className="text-xs text-slate-600">Production Ready</p>
                </div>
                <div>
                  <p className="text-2xl font-bold text-amber-600">4</p>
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
                              <span className="inline-flex items-center gap-2 rounded-full bg-gradient-to-r from-amber-100 to-orange-100 px-3 py-1 text-xs font-bold text-amber-700 shadow-sm">
                                <span className="h-2 w-2 rounded-full bg-amber-600"></span>
                                Active
                              </span>
                              <span className="text-xs font-semibold text-slate-400">
                                {isExpanded ? 'Hide logs' : 'Show logs'}
                              </span>
                            </div>
                          </td>
                        </tr>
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
            <a href="https://monitoring-backend-75jmi7fe7q-uc.a.run.app/health" target="_blank" rel="noopener noreferrer" className="hover:text-emerald-600 hover:underline">API Health</a>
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
}

function MetricCard({ label, value, icon, gradientFrom, gradientTo, lightFrom, lightTo }: MetricCardProps) {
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
          <p className="mt-3 text-xs font-medium text-slate-400">Last 24 hours</p>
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
