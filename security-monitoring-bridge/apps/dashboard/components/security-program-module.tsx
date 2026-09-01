'use client';

export interface SecurityProgramItem {
  id: string;
  title: string;
  description: string;
  phase: string;
  status: 'completed' | 'in_progress' | 'manual' | 'not_verified';
  done: boolean;
  manual: boolean;
  updatedAt: string;
  evidence?: string;
}

export interface SecurityProgramPayload {
  updatedAt: string;
  completedCount: number;
  totalCount: number;
  manualVerifiedCount: number;
  pendingCount: number;
  items: SecurityProgramItem[];
}

function formatUpdatedAt(value: string): string {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    return 'just now';
  }

  return date.toLocaleString('en-US', {
    month: 'short',
    day: 'numeric',
    hour: 'numeric',
    minute: '2-digit',
  });
}

export function SecurityProgramModule({
  program,
}: {
  program: SecurityProgramPayload | null;
}) {
  const items = program?.items || [];
  const completedCount = program?.completedCount ?? 0;
  const totalCount = program?.totalCount ?? items.length;
  const manualVerifiedCount = program?.manualVerifiedCount ?? 0;
  const pendingCount = program?.pendingCount ?? Math.max(totalCount - completedCount, 0);
  const coverage = totalCount > 0 ? Math.round((completedCount / totalCount) * 100) : 0;

  return (
    <section className="mb-10 rounded-2xl border border-sky-200 bg-gradient-to-br from-sky-50 via-white to-indigo-50 p-8 shadow-lg">
      <div className="mb-6 flex flex-wrap items-start justify-between gap-4">
        <div>
          <div className="flex items-center gap-3">
            <span className="text-2xl">🛡️</span>
            <h3 className="text-xl font-bold text-slate-900">Security Program</h3>
          </div>
          <p className="mt-2 max-w-2xl text-sm text-slate-600">
            Live compliance and resilience checks synced from the backend so the dashboard stays current.
          </p>
        </div>
        <div className="rounded-full border border-emerald-200 bg-emerald-50 px-4 py-2 text-xs font-semibold text-emerald-800">
          Live synced {program?.updatedAt ? `• ${formatUpdatedAt(program.updatedAt)}` : '• waiting for data'}
        </div>
      </div>

      <div className="mb-6 grid grid-cols-2 gap-4 md:grid-cols-4">
        <div className="rounded-2xl border border-white/70 bg-white p-4 shadow-sm">
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Coverage</p>
          <p className="mt-2 text-3xl font-black text-slate-900">{coverage}%</p>
        </div>
        <div className="rounded-2xl border border-white/70 bg-white p-4 shadow-sm">
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Completed</p>
          <p className="mt-2 text-3xl font-black text-emerald-600">{completedCount}/{totalCount}</p>
        </div>
        <div className="rounded-2xl border border-white/70 bg-white p-4 shadow-sm">
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Manual Verified</p>
          <p className="mt-2 text-3xl font-black text-sky-600">{manualVerifiedCount}</p>
        </div>
        <div className="rounded-2xl border border-white/70 bg-white p-4 shadow-sm">
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Pending</p>
          <p className="mt-2 text-3xl font-black text-amber-600">{pendingCount}</p>
        </div>
      </div>

      <div className="overflow-hidden rounded-2xl border border-sky-100 bg-white shadow-sm">
        <div className="grid grid-cols-1 gap-px bg-sky-100 md:grid-cols-2 xl:grid-cols-3">
          {items.map((item) => (
            <div key={item.id} className="bg-white p-5">
              <div className="flex items-start justify-between gap-4">
                <div>
                  <p className="text-[11px] font-semibold uppercase tracking-[0.24em] text-slate-400">{item.phase}</p>
                  <h4 className="mt-2 text-sm font-bold text-slate-900">{item.title}</h4>
                </div>
                <span
                  className={[
                    'rounded-full px-3 py-1 text-[11px] font-bold uppercase tracking-[0.18em]',
                    item.manual
                      ? 'bg-sky-100 text-sky-700'
                      : item.done
                        ? 'bg-emerald-100 text-emerald-700'
                        : 'bg-amber-100 text-amber-700',
                  ].join(' ')}
                >
                  {item.manual
                    ? 'Manual verified'
                    : item.done
                      ? 'Completed'
                      : item.status === 'not_verified'
                        ? 'Not verified'
                        : 'In progress'}
                </span>
              </div>

              <p className="mt-3 text-sm leading-6 text-slate-600">{item.description}</p>

              {item.evidence ? (
                <p className="mt-3 rounded-xl bg-slate-50 px-3 py-2 text-xs leading-5 text-slate-500">
                  {item.evidence}
                </p>
              ) : null}

              <div className="mt-4 flex items-center justify-between text-xs text-slate-500">
                <span>{item.done ? 'Included in live dashboard' : 'Awaiting completion'}</span>
                <span>{formatUpdatedAt(item.updatedAt)}</span>
              </div>
            </div>
          ))}
        </div>
      </div>

      <div className="mt-6 grid grid-cols-1 gap-4 rounded-2xl border border-sky-100 bg-white/80 p-5 md:grid-cols-3">
        <div>
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Edge Protection</p>
          <p className="mt-2 text-sm font-semibold text-slate-900">Status follows recorded control evidence</p>
        </div>
        <div>
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Live Updates</p>
          <p className="mt-2 text-sm font-semibold text-slate-900">Backend-driven status refresh on each dashboard poll</p>
        </div>
        <div>
          <p className="text-xs font-semibold uppercase tracking-[0.2em] text-slate-500">Readiness</p>
          <p className="mt-2 text-sm font-semibold text-slate-900">Unverified controls remain visibly pending</p>
        </div>
      </div>
    </section>
  );
}
