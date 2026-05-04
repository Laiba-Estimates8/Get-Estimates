import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { doc, getDoc } from "firebase/firestore";
import { useOutletContext } from "react-router-dom";
import { db } from "../firebase/config";
import {
  currentMonthKeyLocal,
  nextWeekMondayKeyLocal,
  getSocialCalendarDesign,
  getSocialDailyPlatformLinks,
  getSocialReporterDailySubmissionGate,
  getSocialReporterMonthlyReport,
  getSocialReporterWeeklyReport,
  saveSocialCalendarDesign,
  saveSocialDailyPlatformLinks,
  socialCalendarDesignDocId,
  uploadSocialCalendarFeasibilityPdf,
  uploadSocialReporterMonthlyPdf,
  uploadSocialReporterWeeklyPdf,
} from "../firebase/services";
import SuperAdminReporterMonitoring from "../components/SuperAdminReporterMonitoring";

const SOCIAL_DAILY_PLATFORM_LINKS_COLLECTION = "social_daily_platform_links";

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

/**
 * Social reporter monthly/weekly PDF modals apply from this local midnight onward.
 * Before this date, reporters can use daily checklists without compliance uploads.
 * Bump forward if you need to defer the rollout again.
 */
const SOCIAL_REPORTER_COMPLIANCE_EFFECTIVE_START = new Date(2026, 4, 1, 0, 0, 0, 0);

const WEEKDAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

const TAG_OPTIONS = [
  { value: "post", label: "Post" },
  { value: "reel", label: "Reel" },
  { value: "video_shoot", label: "Video Shoot" },
];

function localIsoDate(d) {
  const y = d.getFullYear();
  const mo = String(d.getMonth() + 1).padStart(2, "0");
  const da = String(d.getDate()).padStart(2, "0");
  return `${y}-${mo}-${da}`;
}

/** Inclusive start/end at local noon (stable). */
function atLocalNoon(y, m0, d) {
  return new Date(y, m0, d, 12, 0, 0);
}

/**
 * Rolling window: 15th of earlier month through 15th of later month (inclusive).
 */
function getFifteenthToFifteenthPeriod(reference = new Date()) {
  const y = reference.getFullYear();
  const m = reference.getMonth();
  const d = reference.getDate();

  let startY;
  let startM;
  let endY;
  let endM;

  if (d < 15) {
    if (m === 0) {
      startY = y - 1;
      startM = 11;
    } else {
      startY = y;
      startM = m - 1;
    }
    endY = y;
    endM = m;
  } else {
    startY = y;
    startM = m;
    if (m === 11) {
      endY = y + 1;
      endM = 0;
    } else {
      endY = y;
      endM = m + 1;
    }
  }

  const start = atLocalNoon(startY, startM, 15);
  const end = atLocalNoon(endY, endM, 15);
  return { start, end };
}

/**
 * Current period containing `reference`: 16th of month A → 15th of month B (inclusive).
 */
function getSixteenthToFifteenthContaining(reference = new Date()) {
  const y = reference.getFullYear();
  const m = reference.getMonth();
  const d = reference.getDate();

  let startY;
  let startM;
  let endY;
  let endM;

  if (d >= 16) {
    startY = y;
    startM = m;
    if (m === 11) {
      endY = y + 1;
      endM = 0;
    } else {
      endY = y;
      endM = m + 1;
    }
  } else {
    if (m === 0) {
      startY = y - 1;
      startM = 11;
    } else {
      startY = y;
      startM = m - 1;
    }
    endY = y;
    endM = m;
  }

  const start = atLocalNoon(startY, startM, 16);
  const end = atLocalNoon(endY, endM, 15);
  return { start, end };
}

/** Next full 16th–15th period after the one containing `reference`. */
function getNextSixteenthToFifteenth(reference = new Date()) {
  const cur = getSixteenthToFifteenthContaining(reference);
  const e = cur.end;
  const nextStart = new Date(e.getFullYear(), e.getMonth(), e.getDate() + 1, 12, 0, 0);
  const nextEnd = new Date(nextStart.getFullYear(), nextStart.getMonth() + 1, 15, 12, 0, 0);
  return { start: nextStart, end: nextEnd };
}

function sameLocalDate(a, b) {
  return (
    a.getFullYear() === b.getFullYear() &&
    a.getMonth() === b.getMonth() &&
    a.getDate() === b.getDate()
  );
}

/** True when `d` is strictly after today in the local calendar (future day — no checklist edits). */
function isLocalDateStrictlyAfterToday(d) {
  const now = new Date();
  const t = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
  const x = new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime();
  return x > t;
}

function enumerateDaysInclusive(start, end) {
  const out = [];
  const cur = new Date(start.getFullYear(), start.getMonth(), start.getDate(), 12, 0, 0);
  const endT = new Date(end.getFullYear(), end.getMonth(), end.getDate(), 12, 0, 0);
  while (cur <= endT) {
    out.push(new Date(cur));
    cur.setDate(cur.getDate() + 1);
  }
  return out;
}

function formatPeriodTitle(start, end) {
  const opts = { month: "short", day: "numeric", year: "numeric" };
  const a = start.toLocaleDateString("en-US", opts);
  const b = end.toLocaleDateString("en-US", opts);
  return `${a} – ${b}`;
}

function monthYearHeading(end) {
  return end.toLocaleDateString("en-US", { month: "long", year: "numeric" }).toUpperCase();
}

const SOCIAL_PLATFORMS = [
  { key: "facebook", label: "Facebook" },
  { key: "instagram", label: "Instagram" },
  { key: "threads", label: "Threads" },
  { key: "x", label: "X (Twitter)" },
  { key: "tiktok", label: "Tiktok" },
  { key: "snapchat", label: "Snapchat" },
  { key: "youtube", label: "Youtube" },
  { key: "linkedin", label: "Linked In" },
  { key: "google_business", label: "Google Business Profile" },
];

function getChecklistHeadingForDate(d) {
  const { start } = getFifteenthToFifteenthPeriod(d);
  const kind = getCellKind(d, start);
  if (kind.type === "reel") {
    return { showChecklist: true, heading: "Reel", variant: "reel", videoShoot: false };
  }
  if (kind.type === "post") {
    return {
      showChecklist: true,
      heading: "Post",
      variant: "post",
      videoShoot: Boolean(kind.videoShoot),
    };
  }
  return { showChecklist: false, heading: "", variant: null, videoShoot: false };
}

function getCellKind(date, periodStart) {
  const dow = date.getDay();
  const dom = date.getDate();
  const isWed = dow === 3;
  const isInitialSetupDay = sameLocalDate(date, periodStart) && isWed;

  if (dow === 0 || dow === 6) {
    return { type: "holiday" };
  }

  if (isInitialSetupDay) {
    return { type: "initial_setup" };
  }

  if (dow === 2) {
    return { type: "reel" };
  }

  if (dow === 4) {
    return dom === 16 ? { type: "post" } : { type: "reel" };
  }

  const base = { type: "post" };
  if (isWed && (dom === 6 || dom === 22)) {
    return { ...base, videoShoot: true };
  }
  return base;
}

const ALLOWED = new Set(["post", "reel", "video_shoot"]);

function normalizeTags(arr) {
  if (!Array.isArray(arr)) return [];
  return [...new Set(arr.map((x) => String(x)).filter((x) => ALLOWED.has(x)))];
}

function defaultTagsForDesignDay(date, periodStart) {
  const dow = date.getDay();
  if (dow === 0 || dow === 6) return [];
  const isWed = dow === 3;
  const dom = date.getDate();
  if (sameLocalDate(date, periodStart) && isWed) {
    return ["post"];
  }
  if (dow === 2) {
    return ["reel"];
  }
  if (dow === 4) {
    return dom === 16 ? ["post"] : ["reel"];
  }
  const tags = ["post"];
  if (isWed && (dom === 6 || dom === 22)) {
    tags.push("video_shoot");
  }
  return tags;
}

function buildAssignmentsFromDefaults(periodStart, periodEnd, loaded) {
  const days = enumerateDaysInclusive(periodStart, periodEnd);
  /** @type {Record<string, string[]>} */
  const out = {};
  for (const d of days) {
    const dow = d.getDay();
    if (dow === 0 || dow === 6) continue;
    const key = localIsoDate(d);
    if (loaded && Array.isArray(loaded[key])) {
      out[key] = normalizeTags(loaded[key]);
    } else {
      out[key] = defaultTagsForDesignDay(d, periodStart);
    }
  }
  return out;
}

function CalendarDesignModal({ periodStart, periodEnd, onClose, onSaved }) {
  const pdfInputRef = useRef(null);
  const periodDocId = socialCalendarDesignDocId(periodStart, periodEnd);

  const [assignments, setAssignments] = useState(() =>
    buildAssignmentsFromDefaults(periodStart, periodEnd, null),
  );
  const [feasibilityPdfUrl, setFeasibilityPdfUrl] = useState(null);
  const [feasibilityFile, setFeasibilityFile] = useState(null);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [saveOk, setSaveOk] = useState(false);

  const canSave = Boolean(feasibilityFile || feasibilityPdfUrl);

  const load = useCallback(async () => {
    setLoading(true);
    setError("");
    setSaveOk(false);
    setFeasibilityFile(null);
    if (pdfInputRef.current) pdfInputRef.current.value = "";
    try {
      const res = await getSocialCalendarDesign(periodStart, periodEnd);
      setAssignments(buildAssignmentsFromDefaults(periodStart, periodEnd, res.assignments));
      setFeasibilityPdfUrl(res.feasibilityPdfUrl ?? null);
    } catch (e) {
      setError(e instanceof Error ? e.message : "Failed to load design.");
      setAssignments(buildAssignmentsFromDefaults(periodStart, periodEnd, null));
      setFeasibilityPdfUrl(null);
    } finally {
      setLoading(false);
    }
  }, [periodStart, periodEnd]);

  useEffect(() => {
    load();
  }, [load]);

  useEffect(() => {
    function onKey(e) {
      if (e.key === "Escape") onClose();
    }
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onClose]);

  const days = enumerateDaysInclusive(periodStart, periodEnd);

  async function onSave() {
    if (!canSave) {
      setError("Attach the feasibility PDF for next month — it is required to save this calendar.");
      return;
    }
    setSaving(true);
    setError("");
    setSaveOk(false);
    try {
      let pdfPatch = {};
      if (feasibilityFile) {
        const up = await uploadSocialCalendarFeasibilityPdf(periodDocId, feasibilityFile);
        pdfPatch = { feasibilityPdfUrl: up.feasibilityPdfUrl, feasibilityPdfPath: up.feasibilityPdfPath };
        setFeasibilityPdfUrl(up.feasibilityPdfUrl);
        setFeasibilityFile(null);
        if (pdfInputRef.current) pdfInputRef.current.value = "";
      }
      await saveSocialCalendarDesign({
        start: periodStart,
        end: periodEnd,
        assignments,
        ...pdfPatch,
      });
      setSaveOk(true);
      onSaved?.();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Save failed.");
    } finally {
      setSaving(false);
    }
  }

  function onPdfChange(e) {
    const f = e.target.files?.[0] ?? null;
    setFeasibilityFile(f);
    setSaveOk(false);
    setError("");
  }

  function onSelectChange(iso, event) {
    const vals = Array.from(event.target.selectedOptions, (o) => o.value);
    setAssignments((prev) => ({ ...prev, [iso]: normalizeTags(vals) }));
  }

  return (
    <div
      className="fixed inset-0 z-[100] flex items-start justify-center overflow-y-auto bg-black/45 p-4 py-8"
      role="dialog"
      aria-modal="true"
      aria-labelledby="calendar-design-title"
      onClick={onClose}
    >
      <div
        className="w-full max-w-3xl rounded-[var(--admin-radius-lg)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] shadow-[var(--admin-shadow-card)]"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex flex-col gap-3 border-b border-[var(--admin-border)] px-4 py-3 md:flex-row md:items-center md:justify-between md:px-5">
          <div className="min-w-0">
            <p id="calendar-design-title" className="m-0 text-sm font-semibold text-[var(--admin-text)]">
              Design calendar (16th – 15th)
            </p>
            <p className="mt-0.5 truncate text-xs text-[var(--admin-text-muted)]">
              {formatPeriodTitle(periodStart, periodEnd)}
            </p>
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <button
              className="btn"
              type="button"
              disabled={saving || loading || !canSave}
              title={!canSave ? "Attach feasibility PDF (first time) or keep existing PDF on file" : undefined}
              onClick={onSave}
            >
              {saving ? "Saving…" : "Save"}
            </button>
            <button className="btn btn-outline" type="button" disabled={saving} onClick={onClose}>
              Close
            </button>
          </div>
        </div>

        <div className="border-b border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-4 py-4 md:px-5">
          <p className="m-0 text-xs font-semibold uppercase tracking-wide text-[var(--admin-text-muted)]">
            Feasibility for next month (PDF)
          </p>
          <p className="muted small mt-1 mb-3">
            Required to save this calendar: upload a feasibility document for this period, or keep the PDF already on
            file after the first save.
          </p>
          <div className="rounded-xl border-2 border-dashed border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] px-4 py-5 text-center">
            <input
              ref={pdfInputRef}
              id="social-calendar-feasibility-pdf"
              className="sr-only"
              type="file"
              accept=".pdf,application/pdf"
              onChange={onPdfChange}
            />
            <label htmlFor="social-calendar-feasibility-pdf" className="btn btn-outline inline-block cursor-pointer">
              Choose PDF
            </label>
            {feasibilityFile ? (
              <p className="mt-2 mb-0 text-sm font-medium text-[var(--admin-text)]">{feasibilityFile.name}</p>
            ) : null}
            {feasibilityPdfUrl && !feasibilityFile ? (
              <p className="mt-2 mb-0 text-sm">
                <a
                  className="font-medium text-[var(--admin-accent-strong)] underline"
                  href={feasibilityPdfUrl}
                  target="_blank"
                  rel="noreferrer"
                >
                  Open PDF on file
                </a>
              </p>
            ) : null}
            {!feasibilityPdfUrl && !feasibilityFile ? (
              <p className="muted small mt-2 mb-0">No file selected yet.</p>
            ) : null}
          </div>
        </div>

        <div className="max-h-[min(70vh,640px)] overflow-y-auto px-4 py-3 md:px-5">
          {saveOk ? (
            <p className="mb-3 rounded-lg bg-[rgba(46,125,99,0.12)] px-3 py-2 text-sm text-[var(--admin-success)]">
              Saved to Firebase.
            </p>
          ) : null}
          {error ? <p className="error mb-3">{error}</p> : null}
          {loading ? <p className="muted">Loading saved design…</p> : null}

          <p className="muted small mb-3">
            Save stays disabled until a feasibility PDF is attached (or already saved for this period). For each weekday,
            use the dropdown with Ctrl / Cmd (or long-press on touch) to select Post, Reel, and Video Shoot together when
            needed. Weekends stay holidays.
          </p>

          <ul className="m-0 list-none space-y-2 p-0">
            {days.map((date) => {
              const dow = date.getDay();
              const iso = localIsoDate(date);
              const isWeekend = dow === 0 || dow === 6;

              if (isWeekend) {
                return (
                  <li
                    key={iso}
                    className="flex flex-wrap items-center justify-between gap-2 rounded-lg border border-[var(--admin-border)] bg-[#e4e9ee] px-3 py-2"
                  >
                    <span className="text-sm font-medium text-[var(--admin-text)]">
                      {date.toLocaleDateString("en-US", { weekday: "short", month: "short", day: "numeric" })}
                    </span>
                    <span className="text-xs font-bold tracking-wide text-[var(--admin-text)]">HOLIDAY</span>
                  </li>
                );
              }

              const selected = assignments[iso] ?? [];

              return (
                <li
                  key={iso}
                  className="flex flex-col gap-2 rounded-lg border border-[var(--admin-border)] bg-white px-3 py-2 sm:flex-row sm:items-center sm:justify-between"
                >
                  <span className="shrink-0 text-sm font-medium text-[var(--admin-text)]">
                    {date.toLocaleDateString("en-US", { weekday: "short", month: "short", day: "numeric" })}
                  </span>
                  <label className="min-w-0 flex-1 sm:max-w-xs">
                    <span className="sr-only">Content types for {iso}</span>
                    <select
                      className="ig-input min-h-[4.5rem] w-full py-1 text-sm"
                      multiple
                      size={3}
                      value={selected}
                      onChange={(e) => onSelectChange(iso, e)}
                    >
                      {TAG_OPTIONS.map((opt) => (
                        <option key={opt.value} value={opt.value}>
                          {opt.label}
                        </option>
                      ))}
                    </select>
                  </label>
                </li>
              );
            })}
          </ul>
        </div>
      </div>
    </div>
  );
}

function DailyPlatformChecklist({ selectedDate, onSaved, isSocialReporter, reporterUid }) {
  const dateKey = localIsoDate(selectedDate);
  const { showChecklist, heading, variant, videoShoot } = getChecklistHeadingForDate(selectedDate);
  const today = new Date();
  const isViewingToday = sameLocalDate(selectedDate, today);
  const isFutureDate = isLocalDateStrictlyAfterToday(selectedDate);

  const [dailyGate, setDailyGate] = useState(() => ({ canSubmit: true, message: "" }));

  const [platforms, setPlatforms] = useState(() => {
    /** @type {Record<string, { checked: boolean, url: string }>} */
    const o = {};
    for (const p of SOCIAL_PLATFORMS) {
      o[p.key] = { checked: false, url: "" };
    }
    return o;
  });
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [savedOk, setSavedOk] = useState(false);

  useEffect(() => {
    if (!isSocialReporter || !reporterUid) {
      setDailyGate({ canSubmit: true, message: "" });
      return undefined;
    }
    let cancelled = false;
    (async () => {
      try {
        const g = await getSocialReporterDailySubmissionGate(reporterUid);
        if (cancelled) return;
        setDailyGate({ canSubmit: g.canSubmit, message: g.message ?? "" });
      } catch {
        if (!cancelled) setDailyGate({ canSubmit: true, message: "" });
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [isSocialReporter, reporterUid]);

  useEffect(() => {
    if (!showChecklist || !variant) {
      setLoading(false);
      return;
    }
    let cancelled = false;
    (async () => {
      setLoading(true);
      setError("");
      try {
        const res = await getSocialDailyPlatformLinks(dateKey);
        if (cancelled) return;
        setPlatforms(res.platforms);
      } catch (e) {
        if (!cancelled) {
          setError(e instanceof Error ? e.message : "Failed to load checklist.");
        }
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [dateKey, showChecklist, variant]);

  async function onSave() {
    if (!variant) return;
    if (!dailyGate.canSubmit || isFutureDate) return;
    setSaving(true);
    setError("");
    setSavedOk(false);
    try {
      await saveSocialDailyPlatformLinks(dateKey, platforms, variant, isSocialReporter ? reporterUid : null);
      setSavedOk(true);
      onSaved?.();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Save failed.");
    } finally {
      setSaving(false);
    }
  }

  function setChecked(key, checked) {
    setPlatforms((prev) => ({
      ...prev,
      [key]: { ...prev[key], checked },
    }));
    setSavedOk(false);
  }

  function setUrl(key, url) {
    setPlatforms((prev) => ({
      ...prev,
      [key]: { ...prev[key], url },
    }));
    setSavedOk(false);
  }

  if (!showChecklist) {
    return (
      <section
        className="mt-6 rounded-[var(--admin-radius-md)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-4 shadow-[var(--admin-shadow-card)] md:p-6"
        aria-label="Selected day content type"
      >
        <p className="m-0 text-sm text-[var(--admin-text-muted)]">
          {isViewingToday ? "Today’s" : "This day’s"} calendar slot is not Post or Reel — open a Post or Reel day on the
          calendar to use the platform checklist.
        </p>
      </section>
    );
  }

  return (
    <section
      className="mt-6 rounded-[var(--admin-radius-md)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-4 shadow-[var(--admin-shadow-card)] md:p-6"
      aria-label="Platform links for selected day"
    >
      <p className="muted small mb-3">
        {isViewingToday
          ? "Today"
          : `Selected: ${selectedDate.toLocaleDateString("en-US", { weekday: "short", month: "short", day: "numeric", year: "numeric" })}`}
      </p>
      <div className="mb-4 flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <div className="flex min-w-0 flex-wrap items-center gap-3">
          <h3 className="m-0 text-lg font-semibold text-[var(--admin-text)]">{heading}</h3>
          {videoShoot ? (
            <span
              className="inline-flex items-center gap-2 rounded-full border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-3 py-1.5 text-sm font-medium text-[var(--admin-text)]"
              title="Video shoot is scheduled on the calendar for this day"
            >
              <span
                className="inline-flex h-5 w-5 shrink-0 items-center justify-center rounded-full bg-[var(--admin-success)] text-white"
                aria-hidden="true"
              >
                <svg className="h-3 w-3" viewBox="0 0 12 12" fill="none" xmlns="http://www.w3.org/2000/svg">
                  <path
                    d="M10 3L4.5 8.5L2 6"
                    stroke="currentColor"
                    strokeWidth="1.8"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                </svg>
              </span>
              Video shoot
            </span>
          ) : null}
        </div>
        <button
          className="btn btn-outline shrink-0 self-start sm:self-auto"
          type="button"
          disabled={saving || loading || !dailyGate.canSubmit || isFutureDate}
          onClick={onSave}
        >
          {saving ? "Saving…" : "Save checklist"}
        </button>
      </div>
      {isFutureDate ? (
        <p
          className="mb-4 rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-3 py-2 text-sm text-[var(--admin-text-muted)]"
          role="status"
        >
          Checklists can only be filled for <strong>today or past dates</strong>. Choose an earlier day on the calendar
          above.
        </p>
      ) : null}
      {dailyGate.message ? (
        <p
          className="mb-4 rounded-lg border border-amber-400/50 bg-[rgba(245,158,11,0.08)] px-3 py-2 text-sm text-[var(--admin-text)]"
          role="status"
        >
          {dailyGate.message}
        </p>
      ) : null}
      <p className="muted small mb-4">
        Check the platforms you are using for this day, then add the link for each (optional until you are ready). Pick
        another date on the calendar above if you need to submit or update a past day.
      </p>
      {error ? <p className="error mb-3">{error}</p> : null}
      {savedOk ? (
        <p className="mb-3 rounded-lg bg-[rgba(46,125,99,0.12)] px-3 py-2 text-sm text-[var(--admin-success)]">
          Checklist saved.
        </p>
      ) : null}
      {loading ? (
        <p className="muted">Loading…</p>
      ) : (
        <ul className="m-0 list-none space-y-2 p-0">
          {SOCIAL_PLATFORMS.map(({ key, label }) => {
            const row = platforms[key] ?? { checked: false, url: "" };
            return (
              <li
                key={key}
                className="flex flex-col gap-2 rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-3 py-2.5 sm:flex-row sm:items-center sm:gap-3"
              >
                <span className="min-w-[10rem] shrink-0 text-sm font-medium text-[var(--admin-text)]">{label}</span>
                <div className="flex flex-1 flex-wrap items-center gap-3 sm:justify-end">
                  <label className="flex cursor-pointer items-center gap-2 text-sm text-[var(--admin-text)]">
                    <input
                      type="checkbox"
                      className="h-4 w-4 rounded border-[var(--admin-border)] accent-[var(--admin-accent)]"
                      checked={row.checked}
                      disabled={!dailyGate.canSubmit || isFutureDate}
                      onChange={(e) => setChecked(key, e.target.checked)}
                    />
                    <span className="sr-only">Use {label}</span>
                  </label>
                  <input
                    className="ig-input min-w-0 flex-1 sm:min-w-[200px]"
                    type="url"
                    inputMode="url"
                    autoComplete="off"
                    placeholder="Paste link"
                    value={row.url}
                    disabled={!dailyGate.canSubmit || isFutureDate}
                    onChange={(e) => setUrl(key, e.target.value)}
                  />
                </div>
              </li>
            );
          })}
        </ul>
      )}
    </section>
  );
}

function ContentCalendar({ onOpenDesign, selectedDate, onSelectDate, submittedDateKeys }) {
  const today = new Date();
  const { start, end } = getFifteenthToFifteenthPeriod(today);
  const days = enumerateDaysInclusive(start, end);
  const interactive = typeof onSelectDate === "function";
  const submitted = submittedDateKeys instanceof Set ? submittedDateKeys : new Set();

  const leadPadding = start.getDay();
  const totalCells = leadPadding + days.length;
  const tailPadding = (7 - (totalCells % 7)) % 7;
  const cells = [
    ...Array.from({ length: leadPadding }, () => ({ kind: "empty" })),
    ...days.map((date) => ({ kind: "day", date })),
    ...Array.from({ length: tailPadding }, () => ({ kind: "empty" })),
  ];

  function pickDate(date) {
    onSelectDate?.(new Date(date.getFullYear(), date.getMonth(), date.getDate()));
  }

  return (
    <section
      className="rounded-[var(--admin-radius-md)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-4 shadow-[var(--admin-shadow-card)] md:p-6"
      aria-label="Monthly content calendar"
    >
      <div className="mb-4 flex flex-col gap-3 md:mb-5 md:flex-row md:items-start md:justify-between md:gap-4">
        <div className="min-w-0 flex-1 text-center md:text-center">
          <p className="m-0 text-xs font-semibold tracking-[0.12em] text-[var(--admin-text-muted)]">
            MONTHLY CONTENT CALENDAR
          </p>
          <h3 className="mt-1 text-lg font-normal tracking-wide text-[var(--admin-text)] md:text-xl">
            {monthYearHeading(end)}
          </h3>
          <p className="mt-1 text-sm text-[var(--admin-text-muted)]">{formatPeriodTitle(start, end)}</p>
          {interactive ? (
            <p className="muted small mt-2 mb-0">
              Tap <strong>today or a past day</strong> to fill or edit the daily checklist. Future dates are read-only
              until that day arrives. Days with a green dot already have a saved checklist. Past or today{" "}
              <strong>working days</strong> without a saved checklist are highlighted in{" "}
              <span className="font-semibold text-red-700">red</span>.
            </p>
          ) : null}
        </div>
        {typeof onOpenDesign === "function" ? (
          <div className="flex shrink-0 justify-center md:justify-end">
            <button className="btn whitespace-nowrap" type="button" onClick={onOpenDesign}>
              Design next month (16th – 15th)
            </button>
          </div>
        ) : null}
      </div>

      <div
        className="grid w-full gap-px overflow-x-auto rounded-lg border border-[var(--admin-border)] bg-[var(--admin-border)]"
        style={{ gridTemplateColumns: "repeat(7, minmax(0, 1fr))" }}
      >
        {WEEKDAYS.map((label) => (
          <div
            key={label}
            className="bg-[var(--admin-bg-deep)] px-1 py-2 text-center text-[10px] font-bold tracking-wide text-[var(--admin-text-muted)] md:text-xs"
          >
            {label}
          </div>
        ))}

        {cells.map((cell, idx) => {
          if (cell.kind === "empty") {
            return (
              <div
                key={`e-${idx}`}
                className="min-h-[72px] bg-white/80 md:min-h-[88px]"
                aria-hidden="true"
              />
            );
          }

          const date = cell.date;
          const kind = getCellKind(date, start);
          const isToday = sameLocalDate(date, today);
          const isSelected = selectedDate && sameLocalDate(date, selectedDate);
          const dom = date.getDate();
          const iso = localIsoDate(date);
          const hasSaved = submitted.has(iso);
          const isFuture = isLocalDateStrictlyAfterToday(date);
          const canPick = interactive && !isFuture;

          const baseCell =
            "relative flex min-h-[72px] w-full flex-col items-center justify-start gap-1 border-t border-transparent px-1 py-2 text-center md:min-h-[88px] md:px-2 md:py-2.5";

          const todayRing = isToday
            ? "z-[1] shadow-[inset_0_0_0_2px_var(--admin-accent),0_0_0_1px_rgba(30,111,159,0.35)] bg-[rgba(30,111,159,0.08)]"
            : "";

          const selectedRing =
            isSelected && interactive && !isFuture ? "z-[2] ring-2 ring-amber-500 ring-inset bg-[rgba(245,158,11,0.07)]" : "";

          const cursor =
            interactive && isFuture
              ? "cursor-not-allowed opacity-60"
              : interactive
                ? "cursor-pointer transition hover:brightness-[0.98]"
                : "";
          const commonClass = `${baseCell} ${todayRing} ${selectedRing} ${cursor}`.trim();

          const needsWorkingDayChecklist = kind.type !== "holiday" && !hasSaved && !isFuture;
          const workdaySurface = needsWorkingDayChecklist
            ? "bg-[rgba(254,202,202,0.55)] shadow-[inset_0_0_0_2px_rgba(185,28,28,0.88)]"
            : "bg-white";
          const missingA11y = needsWorkingDayChecklist ? ", checklist not saved" : "";

          const savedDot = hasSaved ? (
            <span
              className="absolute bottom-1.5 left-1/2 h-1.5 w-1.5 -translate-x-1/2 rounded-full bg-[var(--admin-success)]"
              title="Checklist saved"
              aria-hidden="true"
            />
          ) : null;

          const innerHoliday = (
            <>
              <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
              <span className="text-[10px] font-bold tracking-wide text-[var(--admin-text)] md:text-xs">HOLIDAY</span>
              {savedDot}
            </>
          );

          const innerInitial = (
            <>
              <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
              <span className="text-[10px] font-bold uppercase text-[var(--admin-text)] md:text-xs">INITIAL SETUP</span>
              {savedDot}
            </>
          );

          const innerReel = (
            <>
              <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
              <span className="text-[11px] font-bold uppercase text-[#b91c1c] md:text-xs">REEL</span>
              {savedDot}
            </>
          );

          const innerPost = (
            <>
              <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
              <span className="text-[10px] font-bold uppercase text-[var(--admin-text)] md:text-xs">POST</span>
              {kind.videoShoot ? (
                <span className="mt-0.5 rounded px-1.5 py-0.5 text-[9px] font-bold uppercase tracking-wide text-white md:text-[10px] bg-[var(--admin-text)]">
                  VIDEO SHOOT
                </span>
              ) : null}
              {savedDot}
            </>
          );

          if (kind.type === "holiday") {
            if (canPick) {
              return (
                <button
                  key={date.getTime()}
                  type="button"
                  className={`${commonClass} bg-[#e4e9ee]`}
                  aria-label={`${date.toDateString()}, holiday`}
                  onClick={() => pickDate(date)}
                >
                  {innerHoliday}
                </button>
              );
            }
            if (interactive && isFuture) {
              return (
                <div
                  key={date.getTime()}
                  className={`${commonClass} bg-[#e4e9ee]`}
                  title="Future dates cannot be edited yet."
                  aria-label={`${date.toDateString()}, holiday, future`}
                  role="presentation"
                >
                  {innerHoliday}
                </div>
              );
            }
            return (
              <div key={date.getTime()} className={`${commonClass} bg-[#e4e9ee]`} aria-label={`${date.toDateString()}, holiday`}>
                {innerHoliday}
              </div>
            );
          }

          if (kind.type === "initial_setup") {
            if (canPick) {
              return (
                <button
                  key={date.getTime()}
                  type="button"
                  className={`${commonClass} ${workdaySurface}`}
                  aria-label={`${date.toDateString()}, initial setup${missingA11y}`}
                  onClick={() => pickDate(date)}
                >
                  {innerInitial}
                </button>
              );
            }
            if (interactive && isFuture) {
              return (
                <div
                  key={date.getTime()}
                  className={`${commonClass} bg-white`}
                  title="Future dates cannot be edited yet."
                  aria-label={`${date.toDateString()}, initial setup, future`}
                  role="presentation"
                >
                  {innerInitial}
                </div>
              );
            }
            return (
              <div
                key={date.getTime()}
                className={`${commonClass} ${workdaySurface}`}
                aria-label={`${date.toDateString()}, initial setup${missingA11y}`}
              >
                {innerInitial}
              </div>
            );
          }

          if (kind.type === "reel") {
            if (canPick) {
              return (
                <button
                  key={date.getTime()}
                  type="button"
                  className={`${commonClass} ${workdaySurface}`}
                  aria-label={`${date.toDateString()}, reel${missingA11y}`}
                  onClick={() => pickDate(date)}
                >
                  {innerReel}
                </button>
              );
            }
            if (interactive && isFuture) {
              return (
                <div
                  key={date.getTime()}
                  className={`${commonClass} bg-white`}
                  title="Future dates cannot be edited yet."
                  aria-label={`${date.toDateString()}, reel, future`}
                  role="presentation"
                >
                  {innerReel}
                </div>
              );
            }
            return (
              <div key={date.getTime()} className={`${commonClass} ${workdaySurface}`} aria-label={`${date.toDateString()}, reel${missingA11y}`}>
                {innerReel}
              </div>
            );
          }

          if (canPick) {
            return (
              <button
                key={date.getTime()}
                type="button"
                className={`${commonClass} ${workdaySurface}`}
                aria-label={`${date.toDateString()}, post${kind.videoShoot ? ", video shoot" : ""}${missingA11y}`}
                onClick={() => pickDate(date)}
              >
                {innerPost}
              </button>
            );
          }
          if (interactive && isFuture) {
            return (
              <div
                key={date.getTime()}
                className={`${commonClass} bg-white`}
                title="Future dates cannot be edited yet."
                aria-label={`${date.toDateString()}, post${kind.videoShoot ? ", video shoot" : ""}, future`}
                role="presentation"
              >
                {innerPost}
              </div>
            );
          }
          return (
            <div
              key={date.getTime()}
              className={`${commonClass} ${workdaySurface}`}
              aria-label={`${date.toDateString()}, post${kind.videoShoot ? ", video shoot" : ""}${missingA11y}`}
            >
              {innerPost}
            </div>
          );
        })}
      </div>
    </section>
  );
}

function ReporterComplianceGate({ uid, children }) {
  const [loading, setLoading] = useState(true);
  const [monthlyDone, setMonthlyDone] = useState(false);
  const [weeklyDone, setWeeklyDone] = useState(false);
  const [monthlyFile, setMonthlyFile] = useState(null);
  const [weeklyFile, setWeeklyFile] = useState(null);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");

  const refresh = useCallback(async () => {
    if (!uid) return;
    setError("");
    const m = await getSocialReporterMonthlyReport(uid);
    const w = await getSocialReporterWeeklyReport(uid);
    setMonthlyDone(Boolean(m?.pdfUrl));
    setWeeklyDone(Boolean(w?.pdfUrl));
  }, [uid]);

  useEffect(() => {
    if (!uid) {
      setLoading(false);
      return;
    }
    let cancelled = false;
    (async () => {
      setLoading(true);
      try {
        await refresh();
      } finally {
        if (!cancelled) setLoading(false);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [uid, refresh]);

  const needsMonthly = !monthlyDone;
  const needsWeekly = monthlyDone && !weeklyDone;
  const isMonday = new Date().getDay() === 1;
  const monthLabel = currentMonthKeyLocal(new Date());
  const weekLabel = nextWeekMondayKeyLocal(new Date());

  async function submitMonthly() {
    if (!monthlyFile) {
      setError("Choose one PDF file (all platforms combined).");
      return;
    }
    setSaving(true);
    setError("");
    try {
      await uploadSocialReporterMonthlyPdf(uid, monthlyFile);
      setMonthlyFile(null);
      await refresh();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Upload failed.");
    } finally {
      setSaving(false);
    }
  }

  async function submitWeekly() {
    if (!weeklyFile) {
      setError("Choose one PDF file (all platforms combined).");
      return;
    }
    setSaving(true);
    setError("");
    try {
      await uploadSocialReporterWeeklyPdf(uid, weeklyFile);
      setWeeklyFile(null);
      await refresh();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Upload failed.");
    } finally {
      setSaving(false);
    }
  }

  if (!uid) {
    return <>{children}</>;
  }

  if (loading) {
    return (
      <div className="flex min-h-[50vh] flex-col items-center justify-center gap-3">
        <div
          className="h-10 w-10 animate-spin rounded-full border-2 border-[var(--admin-border)] border-t-[var(--admin-accent)]"
          role="status"
          aria-busy="true"
          aria-label="Loading"
        />
        <p className="muted m-0 text-sm">Loading requirements…</p>
      </div>
    );
  }

  if (new Date() < SOCIAL_REPORTER_COMPLIANCE_EFFECTIVE_START) {
    return <>{children}</>;
  }

  if (needsMonthly) {
    return (
      <div
        className="fixed inset-0 z-[200] flex items-center justify-center overflow-y-auto bg-black/50 p-4"
        role="dialog"
        aria-modal="true"
        aria-labelledby="monthly-report-title"
      >
        <div className="w-full max-w-lg rounded-[var(--admin-radius-lg)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-6 shadow-[var(--admin-shadow-card)]">
          <h2 id="monthly-report-title" className="m-0 text-lg font-semibold text-[var(--admin-text)]">
            Monthly report required
          </h2>
          <p className="muted mt-3 text-sm leading-relaxed">
            Before you can submit daily platform checklists, upload <strong>one PDF</strong> for{" "}
            <strong>{monthLabel}</strong> with <strong>all platform reports combined</strong>. This is mandatory.
          </p>
          <p className="muted small mt-2">
            Normally due before the 15th of the month. If that date falls on a holiday or you were away, submit
            as soon as possible in the following days — daily reports stay locked until this file is received.
          </p>
          <label className="ig-field mt-4 block">
            <span className="ig-field-label">Monthly report (PDF)</span>
            <input
              className="ig-input"
              type="file"
              accept=".pdf,application/pdf"
              onChange={(e) => {
                setMonthlyFile(e.target.files?.[0] ?? null);
                setError("");
              }}
            />
          </label>
          {error ? <p className="error mt-2">{error}</p> : null}
          <div className="mt-4">
            <button className="btn" type="button" disabled={saving} onClick={submitMonthly}>
              {saving ? "Uploading…" : "Submit monthly report"}
            </button>
          </div>
        </div>
      </div>
    );
  }

  if (needsWeekly) {
    return (
      <div
        className="fixed inset-0 z-[200] flex items-center justify-center overflow-y-auto bg-black/50 p-4"
        role="dialog"
        aria-modal="true"
        aria-labelledby="weekly-report-title"
      >
        <div className="w-full max-w-lg rounded-[var(--admin-radius-lg)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-6 shadow-[var(--admin-shadow-card)]">
          <h2 id="weekly-report-title" className="m-0 text-lg font-semibold text-[var(--admin-text)]">
            {isMonday ? "Monday: Weekly report required" : "Weekly report required"}
          </h2>
          <p className="muted mt-3 text-sm leading-relaxed">
            Each week you must upload <strong>one PDF</strong> for the <strong>upcoming</strong> week (Monday{" "}
            <strong>{weekLabel}</strong>) with <strong>all platform summaries in that single file</strong>.
            Daily checklists stay locked until this is submitted.
          </p>
          <label className="ig-field mt-4 block">
            <span className="ig-field-label">Weekly report (PDF)</span>
            <input
              className="ig-input"
              type="file"
              accept=".pdf,application/pdf"
              onChange={(e) => {
                setWeeklyFile(e.target.files?.[0] ?? null);
                setError("");
              }}
            />
          </label>
          {error ? <p className="error mt-2">{error}</p> : null}
          <div className="mt-4">
            <button className="btn" type="button" disabled={saving} onClick={submitWeekly}>
              {saving ? "Uploading…" : "Submit weekly report"}
            </button>
          </div>
        </div>
      </div>
    );
  }

  return <>{children}</>;
}

function SocialMediaTrackingPage() {
  const { user, userProfile } = useOutletContext() ?? {};
  const isSocialReporter = userProfile?.role === "social_reporter";

  const [selectedDate, setSelectedDate] = useState(() => new Date());
  const [submittedKeys, setSubmittedKeys] = useState(() => new Set());

  const loadSubmittedKeys = useCallback(async () => {
    const anchor = new Date();
    const { start, end } = getFifteenthToFifteenthPeriod(anchor);
    const dayList = enumerateDaysInclusive(start, end);
    const next = new Set();
    await Promise.all(
      dayList.map(async (d) => {
        const key = localIsoDate(d);
        try {
          const snap = await getDoc(doc(db, SOCIAL_DAILY_PLATFORM_LINKS_COLLECTION, key));
          if (snap.exists()) next.add(key);
        } catch {
          /* ignore */
        }
      }),
    );
    setSubmittedKeys(next);
  }, []);

  useEffect(() => {
    void loadSubmittedKeys();
  }, [loadSubmittedKeys]);

  useEffect(() => {
    const { start, end } = getFifteenthToFifteenthPeriod(new Date());
    const dayList = enumerateDaysInclusive(start, end);
    setSelectedDate((prev) => {
      let next = dayList.some((d) => sameLocalDate(d, prev)) ? prev : new Date();
      if (isLocalDateStrictlyAfterToday(next)) {
        const t = new Date();
        next = new Date(t.getFullYear(), t.getMonth(), t.getDate());
      }
      return next;
    });
  }, []);

  useEffect(() => {
    function onVis() {
      if (document.visibilityState !== "visible") return;
      setSelectedDate((prev) => {
        if (!isLocalDateStrictlyAfterToday(prev)) return prev;
        const t = new Date();
        return new Date(t.getFullYear(), t.getMonth(), t.getDate());
      });
    }
    document.addEventListener("visibilitychange", onVis);
    return () => document.removeEventListener("visibilitychange", onVis);
  }, []);

  const [designOpen, setDesignOpen] = useState(false);
  const [designPeriod, setDesignPeriod] = useState(() => getNextSixteenthToFifteenth(new Date()));
  /** From the 10th of each calendar month until a feasibility PDF exists for the upcoming 16th–15th period. */
  const [showDesignNextMonthButton, setShowDesignNextMonthButton] = useState(false);

  const refreshDesignNextMonthButton = useCallback(async () => {
    const today = new Date();
    if (today.getDate() < 10) {
      setShowDesignNextMonthButton(false);
      return;
    }
    const next = getNextSixteenthToFifteenth(today);
    try {
      const res = await getSocialCalendarDesign(next.start, next.end);
      setShowDesignNextMonthButton(!res.feasibilityPdfUrl);
    } catch {
      setShowDesignNextMonthButton(true);
    }
  }, []);

  useEffect(() => {
    if (isSocialReporter) return undefined;
    void refreshDesignNextMonthButton();
    function onFocus() {
      void refreshDesignNextMonthButton();
    }
    function onVisibility() {
      if (document.visibilityState === "visible") void refreshDesignNextMonthButton();
    }
    window.addEventListener("focus", onFocus);
    document.addEventListener("visibilitychange", onVisibility);
    return () => {
      window.removeEventListener("focus", onFocus);
      document.removeEventListener("visibilitychange", onVisibility);
    };
  }, [isSocialReporter, refreshDesignNextMonthButton]);

  const closeDesign = useCallback(() => setDesignOpen(false), []);

  const openDesign = useCallback(() => {
    setDesignPeriod(getNextSixteenthToFifteenth(new Date()));
    setDesignOpen(true);
  }, []);

  const modal = useMemo(() => {
    if (!designOpen || isSocialReporter) return null;
    return (
      <CalendarDesignModal
        periodStart={designPeriod.start}
        periodEnd={designPeriod.end}
        onClose={closeDesign}
        onSaved={refreshDesignNextMonthButton}
      />
    );
  }, [
    designOpen,
    designPeriod.start,
    designPeriod.end,
    closeDesign,
    isSocialReporter,
    refreshDesignNextMonthButton,
  ]);

  const pageBody = (
    <>
      <header className="section">
        <h2>{isSocialReporter ? "Daily reports" : "Social Media Tracking"}</h2>
        <p className="muted">
          {isSocialReporter
            ? "Complete the required monthly and weekly PDFs when prompted. Then use the calendar to pick a day (including past days in this period), and submit or update the checklist. Days with a green dot already have a saved checklist."
            : user?.uid === PROJECT_OWNER_UID
              ? "Content cadence from the 15th through the 15th. Use the calendar for reference, and the reporter monitoring sections below to review submissions. Design the following 16th–15th cycle in advance when applicable."
              : "Content cadence from the 15th through the 15th. Tap a day to edit that date’s checklist. Design the following 16th–15th cycle in advance."}
        </p>
      </header>

      <ContentCalendar
        onOpenDesign={
          isSocialReporter || !showDesignNextMonthButton ? undefined : openDesign
        }
        selectedDate={selectedDate}
        onSelectDate={setSelectedDate}
        submittedDateKeys={submittedKeys}
      />

      {user?.uid !== PROJECT_OWNER_UID ? (
        <DailyPlatformChecklist
          selectedDate={selectedDate}
          onSaved={loadSubmittedKeys}
          isSocialReporter={isSocialReporter}
          reporterUid={user?.uid}
        />
      ) : null}

      {!isSocialReporter && user?.uid === PROJECT_OWNER_UID ? (
        <SuperAdminReporterMonitoring viewerUid={user.uid} />
      ) : null}

      {modal}
    </>
  );

  if (isSocialReporter && user?.uid) {
    return <ReporterComplianceGate uid={user.uid}>{pageBody}</ReporterComplianceGate>;
  }

  return pageBody;
}

export default SocialMediaTrackingPage;
