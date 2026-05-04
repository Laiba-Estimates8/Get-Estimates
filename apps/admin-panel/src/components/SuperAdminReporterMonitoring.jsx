import { useCallback, useEffect, useMemo, useState } from "react";
import {
  approveReporterDailySubmissionsFromNextMonth,
  getSocialDailyPlatformLinksForReporter,
  listAdminAccounts,
  listSocialCalendarDesigns,
  listSocialReporterMonthlyReports,
  listSocialReporterWeeklyReports,
  SOCIAL_PLATFORM_KEYS,
  SOCIAL_PLATFORM_LABELS,
} from "../firebase/services";

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

function localDateMaxYmd() {
  const t = new Date();
  return `${t.getFullYear()}-${String(t.getMonth() + 1).padStart(2, "0")}-${String(t.getDate()).padStart(2, "0")}`;
}

function localMonthMaxYm() {
  const t = new Date();
  return `${t.getFullYear()}-${String(t.getMonth() + 1).padStart(2, "0")}`;
}

/** ISO Monday YYYY-MM-DD for the local week containing this calendar day. */
function weekMondayKeyFromYmd(ymd) {
  if (!ymd || !/^\d{4}-\d{2}-\d{2}$/.test(ymd)) return "";
  const [y, m, d] = ymd.split("-").map(Number);
  const x = new Date(y, m - 1, d, 12, 0, 0);
  const dow = x.getDay();
  const offset = dow === 0 ? -6 : 1 - dow;
  x.setDate(x.getDate() + offset);
  const yy = x.getFullYear();
  const mo = String(x.getMonth() + 1).padStart(2, "0");
  const da = String(x.getDate()).padStart(2, "0");
  return `${yy}-${mo}-${da}`;
}

function dateInClosedRange(isoDay, startStr, endStr) {
  if (!isoDay || !startStr || !endStr) return false;
  return isoDay >= startStr && isoDay <= endStr;
}

/**
 * @param {{ dateKey: string, contentHint: string, platforms: Record<string, { checked: boolean, url: string }> }} row
 */
function DailySubmissionRow({ row }) {
  const [open, setOpen] = useState(false);
  return (
    <li className="overflow-hidden rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] text-sm">
      <button
        type="button"
        className="flex w-full flex-wrap items-center justify-between gap-2 px-3 py-2.5 text-left transition hover:bg-[rgba(30,111,159,0.06)]"
        onClick={() => setOpen((v) => !v)}
        aria-expanded={open}
      >
        <span className="font-medium text-[var(--admin-text)]">{row.dateKey}</span>
        <span className="flex flex-wrap items-center gap-2">
          {row.contentHint ? (
            <span className="rounded-full border border-[var(--admin-border)] bg-white/80 px-2 py-0.5 text-xs font-semibold uppercase text-[var(--admin-text-muted)]">
              {row.contentHint}
            </span>
          ) : null}
          <span className="text-xs font-medium text-[var(--admin-accent-strong)]">{open ? "Hide details" : "Show details"}</span>
        </span>
      </button>
      {open ? (
        <div className="border-t border-[var(--admin-border)] bg-white/60 px-3 py-3">
          <p className="muted m-0 mb-2 text-xs">Platform checklist saved for this day:</p>
          <ul className="m-0 list-none space-y-0 divide-y divide-[var(--admin-border)] p-0">
            {SOCIAL_PLATFORM_KEYS.map((key) => {
              const p = row.platforms?.[key] ?? { checked: false, url: "" };
              const label = SOCIAL_PLATFORM_LABELS[key] ?? key;
              return (
                <li key={key} className="flex flex-col gap-1 py-2 sm:flex-row sm:items-start sm:gap-3">
                  <span className="min-w-[11rem] shrink-0 text-xs font-semibold text-[var(--admin-text)]">{label}</span>
                  <div className="flex min-w-0 flex-1 flex-col gap-1 text-xs sm:flex-row sm:items-center sm:gap-3">
                    <span className={p.checked ? "font-medium text-[var(--admin-success)]" : "text-[var(--admin-text-muted)]"}>
                      {p.checked ? "Checked (in use)" : "Not checked"}
                    </span>
                    {p.url ? (
                      <a
                        className="truncate font-medium text-[var(--admin-accent-strong)] underline"
                        href={p.url}
                        target="_blank"
                        rel="noreferrer"
                        title={p.url}
                      >
                        {p.url}
                      </a>
                    ) : (
                      <span className="text-[var(--admin-text-muted)]">No link</span>
                    )}
                  </div>
                </li>
              );
            })}
          </ul>
        </div>
      ) : null}
    </li>
  );
}

function CollapsibleSection({ title, defaultOpen, children }) {
  const [open, setOpen] = useState(Boolean(defaultOpen));
  return (
    <section className="mt-4 rounded-[var(--admin-radius-md)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] shadow-[var(--admin-shadow-card)]">
      <button
        type="button"
        className="flex w-full items-center justify-between gap-3 px-4 py-3 text-left text-sm font-semibold text-[var(--admin-text)] md:px-5"
        onClick={() => setOpen((o) => !o)}
        aria-expanded={open}
      >
        <span>{title}</span>
        <span className="text-[var(--admin-text-muted)]" aria-hidden="true">
          {open ? "−" : "+"}
        </span>
      </button>
      {open ? (
        <div className="border-t border-[var(--admin-border)] px-4 pb-4 pt-1 md:px-5">{children}</div>
      ) : null}
    </section>
  );
}

export default function SuperAdminReporterMonitoring({ viewerUid }) {
  const [reporters, setReporters] = useState([]);
  const [selectedUid, setSelectedUid] = useState("");
  const [dailyFilter, setDailyFilter] = useState("");
  const [weeklyFilter, setWeeklyFilter] = useState("");
  const [monthlyFilter, setMonthlyFilter] = useState("");
  const [feasibilityFilter, setFeasibilityFilter] = useState("");
  const [dailyRows, setDailyRows] = useState([]);
  const [weeklyRows, setWeeklyRows] = useState([]);
  const [monthlyRows, setMonthlyRows] = useState([]);
  const [feasibilityRows, setFeasibilityRows] = useState([]);
  const [loading, setLoading] = useState(false);
  const [approvingId, setApprovingId] = useState(null);
  const [error, setError] = useState("");
  const [okMsg, setOkMsg] = useState("");

  useEffect(() => {
    let cancelled = false;
    (async () => {
      try {
        const rows = await listAdminAccounts(500);
        const reps = rows.filter((r) => r.role === "social_reporter");
        if (cancelled) return;
        setReporters(reps);
        setSelectedUid((prev) => (prev && reps.some((x) => x.uid === prev) ? prev : reps[0]?.uid ?? ""));
      } catch {
        if (!cancelled) setReporters([]);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, []);

  const loadReporterData = useCallback(async (uid) => {
    if (!uid) return;
    setLoading(true);
    setError("");
    try {
      const [d, w, m, f] = await Promise.all([
        getSocialDailyPlatformLinksForReporter(uid),
        listSocialReporterWeeklyReports(uid),
        listSocialReporterMonthlyReports(uid),
        listSocialCalendarDesigns(200),
      ]);
      setDailyRows(d);
      setWeeklyRows(w);
      setMonthlyRows(m);
      setFeasibilityRows(f);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to load.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    if (selectedUid) void loadReporterData(selectedUid);
  }, [selectedUid, loadReporterData]);

  async function onApprove(periodDocId) {
    if (!selectedUid || !periodDocId) return;
    setApprovingId(periodDocId);
    setOkMsg("");
    setError("");
    try {
      const { dailySubmissionsAllowedFrom } = await approveReporterDailySubmissionsFromNextMonth(
        selectedUid,
        periodDocId,
      );
      setOkMsg(
        `Approved. This reporter can submit daily checklists starting ${dailySubmissionsAllowedFrom} (first day of the next calendar month).`,
      );
    } catch (e) {
      setError(e instanceof Error ? e.message : "Approve failed.");
    } finally {
      setApprovingId(null);
    }
  }

  const maxDay = localDateMaxYmd();
  const maxMonth = localMonthMaxYm();

  const filteredDaily = useMemo(() => {
    const q = dailyFilter.trim();
    if (!q) return dailyRows;
    const monthPrefix = q.slice(0, 7);
    return dailyRows.filter((r) => r.dateKey.startsWith(monthPrefix));
  }, [dailyRows, dailyFilter]);

  const filteredWeekly = useMemo(() => {
    const q = weeklyFilter.trim();
    if (!q) return weeklyRows;
    const monday = weekMondayKeyFromYmd(q);
    if (!monday) return weeklyRows;
    return weeklyRows.filter((r) => r.weekKey === monday);
  }, [weeklyRows, weeklyFilter]);

  const filteredMonthly = useMemo(() => {
    const q = monthlyFilter.trim();
    if (!q) return monthlyRows;
    return monthlyRows.filter((r) => r.monthKey === q);
  }, [monthlyRows, monthlyFilter]);

  const filteredFeasibility = useMemo(() => {
    const q = feasibilityFilter.trim();
    if (!q) return feasibilityRows;
    return feasibilityRows.filter((r) =>
      dateInClosedRange(q, r.periodStartLocal || "", r.periodEndLocal || ""),
    );
  }, [feasibilityRows, feasibilityFilter]);

  if (viewerUid !== PROJECT_OWNER_UID) {
    return null;
  }

  return (
    <div className="mt-8 space-y-2">
      <div className="flex flex-col gap-2 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <h3 className="m-0 text-base font-semibold text-[var(--admin-text)]">Reporter monitoring (super admin)</h3>
          <p className="muted small mt-1 mb-0">
            Select a Daily reports user to review submissions and approve feasibility unlock schedules.
          </p>
        </div>
        <label className="ig-field max-w-md">
          <span className="ig-field-label">Reporter</span>
          <select className="ig-input" value={selectedUid} onChange={(e) => setSelectedUid(e.target.value)}>
            {reporters.length === 0 ? (
              <option value="">No social reporters</option>
            ) : (
              reporters.map((r) => (
                <option key={r.uid} value={r.uid}>
                  {(r.email || r.fullName || r.uid).slice(0, 48)}
                </option>
              ))
            )}
          </select>
        </label>
      </div>

      {error ? <p className="error">{error}</p> : null}
      {okMsg ? (
        <p className="m-0 rounded-lg bg-[rgba(46,125,99,0.12)] px-3 py-2 text-sm text-[var(--admin-success)]">
          {okMsg}
        </p>
      ) : null}
      {loading ? <p className="muted small m-0">Loading…</p> : null}

      <CollapsibleSection title="Daily submissions (this reporter)" defaultOpen>
        <div className="mb-3 flex flex-col gap-2 sm:flex-row sm:flex-wrap sm:items-end">
          <label className="ig-field min-w-[200px] flex-1">
            <span className="ig-field-label">Filter by date (month)</span>
            <input
              className="ig-input"
              type="date"
              max={maxDay}
              value={dailyFilter}
              onChange={(e) => setDailyFilter(e.target.value)}
            />
          </label>
          {dailyFilter ? (
            <button type="button" className="btn btn-outline self-start py-2 text-sm" onClick={() => setDailyFilter("")}>
              Clear
            </button>
          ) : null}
        </div>
        <p className="muted small mb-3 mt-0">Pick a date to show daily rows in that calendar month (past or today only).</p>
        {dailyRows.length === 0 ? (
          <p className="muted small m-0">
            No saved daily checklists tagged for this user yet. New saves store the reporter UID automatically.
          </p>
        ) : filteredDaily.length === 0 ? (
          <p className="muted small m-0">No entries for the selected month. Try another date or clear the filter.</p>
        ) : (
          <ul className="m-0 max-h-[min(70vh,36rem)] list-none space-y-2 overflow-y-auto p-0">
            {filteredDaily.map((row) => (
              <DailySubmissionRow key={row.dateKey} row={row} />
            ))}
          </ul>
        )}
      </CollapsibleSection>

      <CollapsibleSection title="Weekly reports (download)">
        <div className="mb-3 flex flex-col gap-2 sm:flex-row sm:flex-wrap sm:items-end">
          <label className="ig-field min-w-[200px] flex-1">
            <span className="ig-field-label">Filter by week</span>
            <input
              className="ig-input"
              type="date"
              max={maxDay}
              value={weeklyFilter}
              onChange={(e) => setWeeklyFilter(e.target.value)}
            />
          </label>
          {weeklyFilter ? (
            <button type="button" className="btn btn-outline self-start py-2 text-sm" onClick={() => setWeeklyFilter("")}>
              Clear
            </button>
          ) : null}
        </div>
        <p className="muted small mb-3 mt-0">
          Pick a date; the list filters to the report for the week whose Monday matches that calendar week (Monday
          start).
        </p>
        {weeklyRows.length === 0 ? (
          <p className="muted small m-0">No weekly PDFs.</p>
        ) : filteredWeekly.length === 0 ? (
          <p className="muted small m-0">No report for the week containing that date. Try another date or clear the filter.</p>
        ) : (
          <ul className="m-0 max-h-64 list-none space-y-2 overflow-y-auto p-0">
            {filteredWeekly.map((row) => (
              <li
                key={row.weekKey}
                className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-3 py-2 text-sm"
              >
                <span className="font-mono text-xs">{row.weekKey}</span>
                {row.pdfUrl ? (
                  <a
                    className="btn btn-outline shrink-0 py-1 text-sm"
                    href={row.pdfUrl}
                    target="_blank"
                    rel="noreferrer"
                  >
                    Download PDF
                  </a>
                ) : null}
              </li>
            ))}
          </ul>
        )}
      </CollapsibleSection>

      <CollapsibleSection title="Monthly reports (download)">
        <div className="mb-3 flex flex-col gap-2 sm:flex-row sm:flex-wrap sm:items-end">
          <label className="ig-field min-w-[200px] flex-1">
            <span className="ig-field-label">Filter by month</span>
            <input
              className="ig-input"
              type="month"
              max={maxMonth}
              value={monthlyFilter}
              onChange={(e) => setMonthlyFilter(e.target.value)}
            />
          </label>
          {monthlyFilter ? (
            <button type="button" className="btn btn-outline self-start py-2 text-sm" onClick={() => setMonthlyFilter("")}>
              Clear
            </button>
          ) : null}
        </div>
        {monthlyRows.length === 0 ? (
          <p className="muted small m-0">No monthly PDFs.</p>
        ) : filteredMonthly.length === 0 ? (
          <p className="muted small m-0">No report for that month. Try another month or clear the filter.</p>
        ) : (
          <ul className="m-0 max-h-64 list-none space-y-2 overflow-y-auto p-0">
            {filteredMonthly.map((row) => (
              <li
                key={row.monthKey}
                className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-3 py-2 text-sm"
              >
                <span className="font-mono text-xs">{row.monthKey}</span>
                {row.pdfUrl ? (
                  <a
                    className="btn btn-outline shrink-0 py-1 text-sm"
                    href={row.pdfUrl}
                    target="_blank"
                    rel="noreferrer"
                  >
                    Download PDF
                  </a>
                ) : null}
              </li>
            ))}
          </ul>
        )}
      </CollapsibleSection>

      <CollapsibleSection title="Monthly feasibility (download & approve)">
        <p className="muted small mb-3">
          Approve after reviewing the feasibility PDF. The selected reporter can submit daily platform checklists from the{" "}
          <strong>first day of the next calendar month</strong> onward.
        </p>
        <div className="mb-3 flex flex-col gap-2 sm:flex-row sm:flex-wrap sm:items-end">
          <label className="ig-field min-w-[200px] flex-1">
            <span className="ig-field-label">Filter by date in period</span>
            <input
              className="ig-input"
              type="date"
              max={maxDay}
              value={feasibilityFilter}
              onChange={(e) => setFeasibilityFilter(e.target.value)}
            />
          </label>
          {feasibilityFilter ? (
            <button
              type="button"
              className="btn btn-outline self-start py-2 text-sm"
              onClick={() => setFeasibilityFilter("")}
            >
              Clear
            </button>
          ) : null}
        </div>
        <p className="muted small mb-3 mt-0">Shows feasibility rows whose 16th–15th range includes the day you pick.</p>
        {feasibilityRows.length === 0 ? (
          <p className="muted small m-0">No feasibility PDFs on file.</p>
        ) : filteredFeasibility.length === 0 ? (
          <p className="muted small m-0">No period covers that date. Try another date or clear the filter.</p>
        ) : (
          <ul className="m-0 max-h-80 list-none space-y-3 overflow-y-auto p-0">
            {filteredFeasibility.map((row) => (
              <li
                key={row.id}
                className="rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-3 py-3 text-sm"
              >
                <div className="flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between">
                  <div className="min-w-0">
                    <p className="m-0 font-mono text-xs break-all">
                      {row.periodStartLocal} → {row.periodEndLocal}
                    </p>
                    <p className="muted mt-0.5 mb-0 text-xs">Doc: {row.id}</p>
                  </div>
                  <div className="flex flex-wrap items-center gap-2">
                    {row.feasibilityPdfUrl ? (
                      <a
                        className="btn btn-outline py-1 text-sm"
                        href={row.feasibilityPdfUrl}
                        target="_blank"
                        rel="noreferrer"
                      >
                        Download PDF
                      </a>
                    ) : null}
                    <button
                      type="button"
                      className="btn py-1 text-sm"
                      disabled={approvingId === row.id || !selectedUid}
                      onClick={() => onApprove(row.id)}
                    >
                      {approvingId === row.id ? "Saving…" : "Approve"}
                    </button>
                  </div>
                </div>
              </li>
            ))}
          </ul>
        )}
      </CollapsibleSection>
    </div>
  );
}
