import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useOutletContext } from "react-router-dom";
import {
  addSocialContentPlannerSectionComment,
  getSocialCalendarDesign,
  getSocialContentPlannerDay,
  getSocialDailyPlatformLinks,
  getSocialReporterDailySubmissionGate,
  markSocialContentPlannerFinalComment,
  saveSocialCalendarDesign,
  saveSocialContentPlannerDayType,
  saveSocialContentPlannerSectionIdea,
  saveSocialDailyPlatformLinks,
  socialCalendarDesignDocId,
  SOCIAL_CONTENT_TYPES,
  uploadSocialCalendarFeasibilityPdf,
  uploadSocialContentPlannerSectionImage,
} from "../firebase/services";
import { toFriendlyError } from "../utils/format";

const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

const WEEKDAYS = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];
const WEEKDAYS_MONDAY_FIRST = ["MON", "TUE", "WED", "THU", "FRI", "SAT", "SUN"];

const TAG_OPTIONS = [
  { value: "post", label: "Post" },
  { value: "reel", label: "Reel" },
  { value: "video_shoot", label: "Video Shoot" },
];

function normalizeRoleKey(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/[_\s-]/g, "");
}

function userHasAnyRole(userProfile, roleKeys) {
  const wanted = new Set(roleKeys);
  const primary = normalizeRoleKey(userProfile?.role);
  if (wanted.has(primary)) return true;
  const roles = Array.isArray(userProfile?.roles) ? userProfile.roles : [];
  return roles.some((role) => wanted.has(normalizeRoleKey(role)));
}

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

function getCalendarMonthPeriod(reference = new Date()) {
  const start = atLocalNoon(reference.getFullYear(), reference.getMonth(), 1);
  const end = atLocalNoon(reference.getFullYear(), reference.getMonth() + 1, 0);
  return { start, end };
}

function mondayFirstLeadPadding(date) {
  return (date.getDay() + 6) % 7;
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

const SOCIAL_CONTENT_TARGETS = {
  videos: 5,
  reels: 3,
  statics: 8,
};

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
      setError(toFriendlyError(e, "Failed to load design."));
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
      setError(toFriendlyError(e, "Save failed."));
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
          {loading ? (
            <p className="admin-loading">
              <span className="admin-spinner" aria-hidden="true" />
              Loading saved design…
            </p>
          ) : null}

          <p className="muted small mb-3">
            Attach the feasibility PDF (or keep the one already on file) to save the calendar. Weekends are holidays.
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
          setError(toFriendlyError(e, "Failed to load checklist."));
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
      setError(toFriendlyError(e, "Save failed."));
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
        <p className="admin-loading">
          <span className="admin-spinner" aria-hidden="true" />
          Loading…
        </p>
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
              Tap a day to fill its checklist. Days with a green dot are saved; days highlighted in{" "}
              <span className="font-semibold text-red-700">red</span> still need one.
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
            ? "z-[1] shadow-[inset_0_0_0_2px_var(--admin-accent),0_0_0_1px_rgba(63,127,98,0.35)] bg-[rgba(63,127,98,0.08)]"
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

function commentTimestampLabel(value) {
  if (!value) return "";
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) return "";
  return d.toLocaleString("en-US", { month: "short", day: "numeric", hour: "numeric", minute: "2-digit" });
}

function ProgressCountPill({ count, target }) {
  const safeTarget = Math.max(1, Number(target ?? 0));
  const safeCount = Math.max(0, Number(count ?? 0));
  const pct = Math.min(100, Math.round((safeCount / safeTarget) * 100));
  return (
    <span
      className="grid min-h-9 min-w-[4.75rem] shrink-0 place-items-center rounded-full p-0.5"
      style={{
        background: `conic-gradient(var(--admin-accent) ${pct}%, var(--admin-border) ${pct}% 100%)`,
      }}
      aria-label={`${safeCount} of ${safeTarget} planned`}
      title={`${safeCount}/${safeTarget}`}
    >
      <span className="grid h-full w-full min-w-[4.25rem] place-items-center rounded-full bg-[#eef5f8] px-3 py-1 text-base font-black text-[var(--admin-text)]">
        {safeCount}/{safeTarget}
      </span>
    </span>
  );
}

function SocialContentPlannerCalendar({
  onOpenDesign,
  selectedDate,
  onSelectDate,
  plannerDays,
  onContentTypeChange,
  savingTypeKey,
}) {
  const today = new Date();
  const { start, end } = getCalendarMonthPeriod(today);
  const days = enumerateDaysInclusive(start, end);
  const leadPadding = mondayFirstLeadPadding(start);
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
        <div className="min-w-0 flex-1 text-center">
          <p className="m-0 text-xs font-semibold tracking-[0.12em] text-[var(--admin-text-muted)]">
            MONTHLY CONTENT CALENDAR
          </p>
          <h3 className="mt-1 text-lg font-normal tracking-wide text-[var(--admin-text)] md:text-xl">
            {monthYearHeading(end)}
          </h3>
          <p className="mt-1 text-sm text-[var(--admin-text-muted)]">{formatPeriodTitle(start, end)}</p>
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
        {WEEKDAYS_MONDAY_FIRST.map((label) => (
          <div
            key={label}
            className="bg-[var(--admin-bg-deep)] px-1 py-2 text-center text-[10px] font-bold tracking-wide text-[var(--admin-text-muted)] md:text-xs"
          >
            {label}
          </div>
        ))}

        {cells.map((cell, idx) => {
          if (cell.kind === "empty") {
            return <div key={`e-${idx}`} className="min-h-[104px] bg-white/80" aria-hidden="true" />;
          }

          const date = cell.date;
          const iso = localIsoDate(date);
          const plannedType = plannerDays?.[iso]?.contentType ?? "";
          const isToday = sameLocalDate(date, today);
          const isSelected = selectedDate && sameLocalDate(date, selectedDate);
          const surface = isToday ? "bg-[rgba(63,127,98,0.08)]" : "bg-white";
          const rings = `${isToday ? "shadow-[inset_0_0_0_2px_var(--admin-accent)]" : ""} ${
            isSelected ? "ring-2 ring-amber-500 ring-inset" : ""
          }`;

          return (
            <div key={iso} className={`min-h-[104px] px-1.5 py-2 text-center ${surface} ${rings}`.trim()}>
              <button
                type="button"
                className="mb-2 w-full rounded bg-transparent px-1 py-1 text-sm font-semibold text-[var(--admin-text)] transition hover:bg-[rgba(63,127,98,0.08)]"
                onClick={() => pickDate(date)}
              >
                {date.getDate()}
              </button>
              <select
                className="ig-input w-full px-1 py-1 text-[11px]"
                value={plannedType}
                disabled={savingTypeKey === iso}
                onChange={(e) => {
                  void onContentTypeChange?.(iso, e.target.value);
                  pickDate(date);
                }}
                aria-label={`Content type for ${iso}`}
              >
                <option value="">Choose</option>
                {SOCIAL_CONTENT_TYPES.map((type) => (
                  <option key={type.key} value={type.key}>
                    {type.label}
                  </option>
                ))}
              </select>
            </div>
          );
        })}
      </div>
    </section>
  );
}

function SocialContentDayPlanner({
  selectedDate,
  plannerDay,
  plannerDays,
  onReload,
  actor,
  canMarkFinal,
  isSocialReporter,
  reporterUid,
}) {
  const dateKey = localIsoDate(selectedDate);
  const [dailyGate, setDailyGate] = useState(() => ({ canSubmit: true, message: "" }));
  const [openSections, setOpenSections] = useState(() => ({ videos: true, reels: false, statics: false }));
  const [ideaDrafts, setIdeaDrafts] = useState({});
  const [commentDrafts, setCommentDrafts] = useState({});
  const [busyKey, setBusyKey] = useState("");
  const [error, setError] = useState("");
  const [okMessage, setOkMessage] = useState("");

  useEffect(() => {
    const next = {};
    for (const { key } of SOCIAL_CONTENT_TYPES) {
      next[key] = plannerDay?.sections?.[key]?.ideaText ?? "";
    }
    setIdeaDrafts(next);
    setCommentDrafts({});
    setError("");
    setOkMessage("");
  }, [dateKey, plannerDay]);

  useEffect(() => {
    if (!isSocialReporter || !reporterUid) {
      setDailyGate({ canSubmit: true, message: "" });
      return undefined;
    }
    let cancelled = false;
    (async () => {
      try {
        const g = await getSocialReporterDailySubmissionGate(reporterUid);
        if (!cancelled) setDailyGate({ canSubmit: g.canSubmit, message: g.message ?? "" });
      } catch {
        if (!cancelled) setDailyGate({ canSubmit: true, message: "" });
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [isSocialReporter, reporterUid]);

  const canEdit = !isSocialReporter || dailyGate.canSubmit;
  const contentCounts = useMemo(() => {
    const counts = { videos: 0, reels: 0, statics: 0 };
    for (const day of Object.values(plannerDays ?? {})) {
      const key = day?.contentType;
      if (Object.prototype.hasOwnProperty.call(counts, key)) {
        counts[key] += 1;
      }
    }
    return counts;
  }, [plannerDays]);

  function toggleSection(key) {
    setOpenSections((prev) => ({ ...prev, [key]: !prev[key] }));
  }

  async function runSectionAction(sectionKey, actionName, fn) {
    if (!canEdit) return;
    setBusyKey(`${sectionKey}:${actionName}`);
    setError("");
    setOkMessage("");
    try {
      await fn();
      await onReload?.();
      setOkMessage("Saved.");
    } catch (e) {
      setError(toFriendlyError(e, "Save failed."));
    } finally {
      setBusyKey("");
    }
  }

  function onSaveIdea(sectionKey) {
    return runSectionAction(sectionKey, "idea", () =>
      saveSocialContentPlannerSectionIdea(dateKey, sectionKey, ideaDrafts[sectionKey] ?? "", actor),
    );
  }

  function onUploadImage(sectionKey, file) {
    if (!file) return undefined;
    return runSectionAction(sectionKey, "image", () =>
      uploadSocialContentPlannerSectionImage(dateKey, sectionKey, file, actor),
    );
  }

  function onAddComment(sectionKey) {
    return runSectionAction(sectionKey, "comment", async () => {
      await addSocialContentPlannerSectionComment(dateKey, sectionKey, commentDrafts[sectionKey] ?? "", actor);
      setCommentDrafts((prev) => ({ ...prev, [sectionKey]: "" }));
    });
  }

  function onMarkFinal(sectionKey, commentId) {
    if (!canMarkFinal) return undefined;
    return runSectionAction(sectionKey, "final", () =>
      markSocialContentPlannerFinalComment(dateKey, sectionKey, commentId, actor),
    );
  }

  return (
    <section className="mt-6 space-y-3" aria-label="Daily content planner">
      <div className="rounded-[var(--admin-radius-md)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-4 shadow-[var(--admin-shadow-card)] md:p-5">
        <p className="m-0 text-xs font-semibold uppercase tracking-wide text-[var(--admin-text-muted)]">
          Selected date
        </p>
        <h3 className="mt-1 mb-0 text-lg font-semibold text-[var(--admin-text)]">
          {selectedDate.toLocaleDateString("en-US", { weekday: "long", month: "short", day: "numeric", year: "numeric" })}
        </h3>
      </div>

      {dailyGate.message ? (
        <p
          className="m-0 rounded-lg border border-amber-400/50 bg-[rgba(245,158,11,0.08)] px-3 py-2 text-sm text-[var(--admin-text)]"
          role="status"
        >
          {dailyGate.message}
        </p>
      ) : null}
      {error ? <p className="error m-0">{error}</p> : null}
      {okMessage ? (
        <p className="m-0 rounded-lg bg-[rgba(46,125,99,0.12)] px-3 py-2 text-sm text-[var(--admin-success)]">
          {okMessage}
        </p>
      ) : null}

      {SOCIAL_CONTENT_TYPES.map(({ key, label }) => {
        const section = plannerDay?.sections?.[key] ?? {};
        const comments = Array.isArray(section.comments) ? section.comments : [];
        const finalComment = comments.find((comment) => comment.id === section.finalCommentId) ?? null;
        const isOpen = Boolean(openSections[key]);
        const isBusy = busyKey.startsWith(`${key}:`);
        const count = contentCounts[key] ?? 0;
        const target = SOCIAL_CONTENT_TARGETS[key] ?? 0;

        return (
          <article
            key={key}
            className="overflow-hidden rounded-[var(--admin-radius-md)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] shadow-[var(--admin-shadow-card)]"
          >
            <button
              type="button"
              className="flex w-full flex-wrap items-center justify-between gap-3 px-4 py-3 text-left md:flex-nowrap md:px-5"
              onClick={() => toggleSection(key)}
              aria-expanded={isOpen}
            >
              <span className="min-w-0">
                <span className="flex flex-wrap items-center gap-3">
                  <span className="text-lg font-semibold text-[var(--admin-text)]">{label}</span>
                  <ProgressCountPill count={count} target={target} />
                </span>
                <span className="mt-0.5 block text-xs text-[var(--admin-text-muted)]">
                  {comments.length} comment{comments.length === 1 ? "" : "s"}
                  {plannerDay?.contentType === key ? " · selected on calendar" : ""}
                </span>
              </span>
              <span className="ml-auto flex shrink-0 items-center gap-3">
                <span className="rounded border border-[var(--admin-border)] px-3 py-1 text-xl leading-none text-[var(--admin-text)]">
                  {isOpen ? "−" : "+"}
                </span>
              </span>
            </button>

            {isOpen ? (
              <div className="space-y-4 border-t border-[var(--admin-border)] p-4 md:p-5">
                <div className="grid gap-4 md:grid-cols-[minmax(0,0.9fr)_minmax(0,1.1fr)]">
                  <div className="rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-3">
                    <p className="m-0 mb-2 text-xs font-semibold uppercase tracking-wide text-[var(--admin-text-muted)]">
                      Picture
                    </p>
                    {section.imageUrl ? (
                      <img
                        className="mb-3 aspect-[4/3] w-full rounded-lg border border-[var(--admin-border)] object-cover"
                        src={section.imageUrl}
                        alt={`${label} visual`}
                      />
                    ) : (
                      <div className="mb-3 flex aspect-[4/3] w-full items-center justify-center rounded-lg border border-dashed border-[var(--admin-border)] bg-white text-sm text-[var(--admin-text-muted)]">
                        No picture
                      </div>
                    )}
                    <input
                      className="ig-input"
                      type="file"
                      accept="image/*"
                      disabled={!canEdit || isBusy}
                      onChange={(e) => {
                        const file = e.target.files?.[0] ?? null;
                        void onUploadImage(key, file);
                        e.target.value = "";
                      }}
                    />
                  </div>

                  <label className="rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-3">
                    <span className="mb-2 block text-xs font-semibold uppercase tracking-wide text-[var(--admin-text-muted)]">
                      Idea text
                    </span>
                    <textarea
                      className="ig-input min-h-[11rem] resize-y"
                      value={ideaDrafts[key] ?? ""}
                      disabled={!canEdit || isBusy}
                      onChange={(e) => setIdeaDrafts((prev) => ({ ...prev, [key]: e.target.value }))}
                      placeholder={`Write the ${label.toLowerCase()} idea for this date`}
                    />
                    <div className="mt-3 flex justify-end">
                      <button
                        className="btn btn-outline py-2 text-sm"
                        type="button"
                        disabled={!canEdit || isBusy}
                        onClick={() => void onSaveIdea(key)}
                      >
                        {busyKey === `${key}:idea` ? "Saving…" : "Save idea"}
                      </button>
                    </div>
                  </label>
                </div>

                <div className="rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-3">
                  <p className="m-0 mb-2 text-xs font-semibold uppercase tracking-wide text-[var(--admin-text-muted)]">
                    Comments
                  </p>
                  {comments.length === 0 ? (
                    <p className="muted small m-0 mb-3">No comments yet.</p>
                  ) : (
                    <ul className="m-0 mb-3 list-none space-y-2 p-0">
                      {comments.map((comment) => {
                        const isFinal = comment.id === section.finalCommentId;
                        return (
                          <li
                            key={comment.id}
                            className={`rounded-lg border px-3 py-2 text-sm ${
                              isFinal
                                ? "border-[var(--admin-success)] bg-[rgba(46,125,99,0.10)]"
                                : "border-[var(--admin-border)] bg-white"
                            }`}
                          >
                            <div className="mb-1 flex flex-wrap items-center justify-between gap-2">
                              <span className="font-semibold text-[var(--admin-text)]">
                                {comment.authorName || "Admin"}
                              </span>
                              <span className="text-xs text-[var(--admin-text-muted)]">
                                {commentTimestampLabel(comment.createdAtIso)}
                              </span>
                            </div>
                            <p className="m-0 whitespace-pre-wrap text-[var(--admin-text)]">{comment.body}</p>
                            <div className="mt-2 flex flex-wrap items-center justify-between gap-2">
                              {isFinal ? (
                                <span className="text-xs font-semibold uppercase tracking-wide text-[var(--admin-success)]">
                                  Final conclusion
                                </span>
                              ) : (
                                <span />
                              )}
                              {canMarkFinal ? (
                                <button
                                  className="btn btn-outline py-1 text-xs"
                                  type="button"
                                  disabled={isBusy || isFinal}
                                  onClick={() => void onMarkFinal(key, comment.id)}
                                >
                                  {isFinal ? "Marked final" : "Mark final"}
                                </button>
                              ) : null}
                            </div>
                          </li>
                        );
                      })}
                    </ul>
                  )}

                  <div className="flex flex-col gap-2 sm:flex-row">
                    <input
                      className="ig-input min-w-0 flex-1"
                      type="text"
                      value={commentDrafts[key] ?? ""}
                      disabled={!canEdit || isBusy}
                      onChange={(e) => setCommentDrafts((prev) => ({ ...prev, [key]: e.target.value }))}
                      placeholder="Add a comment"
                    />
                    <button
                      className="btn shrink-0"
                      type="button"
                      disabled={!canEdit || isBusy || !String(commentDrafts[key] ?? "").trim()}
                      onClick={() => void onAddComment(key)}
                    >
                      {busyKey === `${key}:comment` ? "Adding…" : "Comment"}
                    </button>
                  </div>
                </div>

                <div className="rounded-lg border border-[var(--admin-border)] bg-white p-3">
                  <p className="m-0 mb-2 text-xs font-semibold uppercase tracking-wide text-[var(--admin-text-muted)]">
                    Final conclusion
                  </p>
                  {finalComment ? (
                    <p className="m-0 whitespace-pre-wrap text-sm text-[var(--admin-text)]">{finalComment.body}</p>
                  ) : (
                    <p className="muted small m-0">No final conclusion marked yet.</p>
                  )}
                </div>
              </div>
            ) : null}
          </article>
        );
      })}
    </section>
  );
}
function SocialMediaTrackingPage() {
  const { user, userProfile } = useOutletContext() ?? {};
  const isSocialReporter = userHasAnyRole(userProfile, ["socialreporter"]);

  const [selectedDate, setSelectedDate] = useState(() => new Date());
  const [plannerDays, setPlannerDays] = useState({});
  const [plannerLoading, setPlannerLoading] = useState(false);
  const [plannerError, setPlannerError] = useState("");
  const [savingTypeKey, setSavingTypeKey] = useState("");

  const actor = useMemo(
    () => ({
      uid: user?.uid ?? "",
      name: userProfile?.fullName ?? userProfile?.name ?? userProfile?.displayName ?? user?.email ?? "Admin",
      role: userProfile?.role ?? "",
    }),
    [user?.email, user?.uid, userProfile],
  );

  const loadPlannerDays = useCallback(async () => {
    const anchor = new Date();
    const { start, end } = getCalendarMonthPeriod(anchor);
    const dayList = enumerateDaysInclusive(start, end);
    setPlannerLoading(true);
    setPlannerError("");
    try {
      const rows = await Promise.all(dayList.map((d) => getSocialContentPlannerDay(localIsoDate(d))));
      setPlannerDays(Object.fromEntries(rows.map((row) => [row.dateKey, row])));
    } catch (e) {
      setPlannerError(`Load planner days: ${toFriendlyError(e, "Failed to load content planner.")}`);
    } finally {
      setPlannerLoading(false);
    }
  }, []);

  useEffect(() => {
    void loadPlannerDays();
  }, [loadPlannerDays]);

  useEffect(() => {
    const { start, end } = getCalendarMonthPeriod(new Date());
    const dayList = enumerateDaysInclusive(start, end);
    setSelectedDate((prev) => {
      return dayList.some((d) => sameLocalDate(d, prev)) ? prev : new Date();
    });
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

  async function onCalendarContentTypeChange(dateKey, contentType) {
    setSavingTypeKey(dateKey);
    setPlannerError("");
    try {
      await saveSocialContentPlannerDayType(dateKey, contentType, actor);
      const nextDay = await getSocialContentPlannerDay(dateKey);
      setPlannerDays((prev) => ({ ...prev, [dateKey]: nextDay }));
    } catch (e) {
      setPlannerError(`Save calendar type (${dateKey}): ${toFriendlyError(e, "Failed to save calendar type.")}`);
    } finally {
      setSavingTypeKey("");
    }
  }

  const pageBody = (
    <>
      <header className="section">
        <h2>{isSocialReporter ? "Daily reports" : "Social Media Tracking"}</h2>
        <p className="muted">
          {isSocialReporter
            ? "Submit the monthly and weekly PDFs when prompted, then plan content ideas and comments by date."
            : user?.uid === PROJECT_OWNER_UID
              ? "Plan the monthly content calendar, mark final conclusions, and review reporter submissions below."
              : "Plan the monthly content calendar, add ideas, and collaborate on comments by date."}
        </p>
      </header>

      {plannerError ? <p className="error">{plannerError}</p> : null}
      {plannerLoading ? (
        <p className="admin-loading">
          <span className="admin-spinner" aria-hidden="true" />
          Loading content planner…
        </p>
      ) : null}

      <SocialContentPlannerCalendar
        onOpenDesign={
          isSocialReporter || !showDesignNextMonthButton ? undefined : openDesign
        }
        selectedDate={selectedDate}
        onSelectDate={setSelectedDate}
        plannerDays={plannerDays}
        onContentTypeChange={onCalendarContentTypeChange}
        savingTypeKey={savingTypeKey}
      />

      <SocialContentDayPlanner
        selectedDate={selectedDate}
        plannerDay={plannerDays[localIsoDate(selectedDate)]}
        plannerDays={plannerDays}
        onReload={loadPlannerDays}
        actor={actor}
        canMarkFinal={!isSocialReporter}
        isSocialReporter={isSocialReporter}
        reporterUid={user?.uid}
      />

      {modal}
    </>
  );

  return pageBody;
}

export default SocialMediaTrackingPage;
