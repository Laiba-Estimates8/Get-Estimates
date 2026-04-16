import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  getSocialCalendarDesign,
  getSocialDailyPlatformLinks,
  saveSocialCalendarDesign,
  saveSocialDailyPlatformLinks,
  socialCalendarDesignDocId,
  uploadSocialCalendarFeasibilityPdf,
} from "../firebase/services";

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

function getTodayChecklistHeading(today) {
  const { start } = getFifteenthToFifteenthPeriod(today);
  const kind = getCellKind(today, start);
  if (kind.type === "reel") {
    return { showChecklist: true, heading: "Reel", variant: "reel" };
  }
  if (kind.type === "post") {
    return { showChecklist: true, heading: "Post", variant: "post" };
  }
  return { showChecklist: false, heading: "", variant: null };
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

  if (dow === 2 || dow === 4) {
    return { type: "reel" };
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
  if (dow === 2 || dow === 4) {
    return ["reel"];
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

function CalendarDesignModal({ periodStart, periodEnd, onClose }) {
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

function TodayPlatformChecklist() {
  const today = new Date();
  const dateKey = localIsoDate(today);
  const { showChecklist, heading, variant } = getTodayChecklistHeading(today);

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
    setSaving(true);
    setError("");
    setSavedOk(false);
    try {
      await saveSocialDailyPlatformLinks(dateKey, platforms, variant);
      setSavedOk(true);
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
        aria-label="Today’s content type"
      >
        <p className="m-0 text-sm text-[var(--admin-text-muted)]">
          Today’s calendar slot is not Post or Reel — the platform checklist appears on Post and Reel days only.
        </p>
      </section>
    );
  }

  return (
    <section
      className="mt-6 rounded-[var(--admin-radius-md)] border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-4 shadow-[var(--admin-shadow-card)] md:p-6"
      aria-label="Platform links for today"
    >
      <div className="mb-4 flex flex-col gap-2 sm:flex-row sm:items-center sm:justify-between">
        <h3 className="m-0 text-lg font-semibold text-[var(--admin-text)]">{heading}</h3>
        <button className="btn btn-outline shrink-0" type="button" disabled={saving || loading} onClick={onSave}>
          {saving ? "Saving…" : "Save checklist"}
        </button>
      </div>
      <p className="muted small mb-4">
        Check the platforms you are using today, then add the link for each (optional until you are ready).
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

function ContentCalendar({ onOpenDesign }) {
  const today = new Date();
  const { start, end } = getFifteenthToFifteenthPeriod(today);
  const days = enumerateDaysInclusive(start, end);

  const leadPadding = start.getDay();
  const totalCells = leadPadding + days.length;
  const tailPadding = (7 - (totalCells % 7)) % 7;
  const cells = [
    ...Array.from({ length: leadPadding }, () => ({ kind: "empty" })),
    ...days.map((date) => ({ kind: "day", date })),
    ...Array.from({ length: tailPadding }, () => ({ kind: "empty" })),
  ];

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
          const dom = date.getDate();

          const baseCell =
            "relative flex min-h-[72px] flex-col items-center justify-start gap-1 border-t border-transparent px-1 py-2 text-center md:min-h-[88px] md:px-2 md:py-2.5";

          const todayRing = isToday
            ? "z-[1] shadow-[inset_0_0_0_2px_var(--admin-accent),0_0_0_1px_rgba(30,111,159,0.35)] bg-[rgba(30,111,159,0.08)]"
            : "";

          if (kind.type === "holiday") {
            return (
              <div
                key={date.getTime()}
                className={`${baseCell} ${todayRing} bg-[#e4e9ee]`}
                aria-label={`${date.toDateString()}, holiday`}
              >
                <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
                <span className="text-[10px] font-bold tracking-wide text-[var(--admin-text)] md:text-xs">
                  HOLIDAY
                </span>
              </div>
            );
          }

          if (kind.type === "initial_setup") {
            return (
              <div
                key={date.getTime()}
                className={`${baseCell} ${todayRing} bg-white`}
                aria-label={`${date.toDateString()}, initial setup`}
              >
                <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
                <span className="text-[10px] font-bold uppercase text-[var(--admin-text)] md:text-xs">
                  INITIAL SETUP
                </span>
              </div>
            );
          }

          if (kind.type === "reel") {
            return (
              <div
                key={date.getTime()}
                className={`${baseCell} ${todayRing} bg-white`}
                aria-label={`${date.toDateString()}, reel`}
              >
                <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
                <span className="text-[11px] font-bold uppercase text-[#b91c1c] md:text-xs">REEL</span>
              </div>
            );
          }

          return (
            <div
              key={date.getTime()}
              className={`${baseCell} ${todayRing} bg-white`}
              aria-label={`${date.toDateString()}, post${kind.videoShoot ? ", video shoot" : ""}`}
            >
              <span className="text-[11px] font-semibold text-[var(--admin-text)] md:text-xs">{dom}</span>
              <span className="text-[10px] font-bold uppercase text-[var(--admin-text)] md:text-xs">POST</span>
              {kind.videoShoot ? (
                <span className="mt-0.5 rounded px-1.5 py-0.5 text-[9px] font-bold uppercase tracking-wide text-white md:text-[10px] bg-[var(--admin-text)]">
                  VIDEO SHOOT
                </span>
              ) : null}
            </div>
          );
        })}
      </div>
    </section>
  );
}

function SocialMediaTrackingPage() {
  const [designOpen, setDesignOpen] = useState(false);
  const [designPeriod, setDesignPeriod] = useState(() => getNextSixteenthToFifteenth(new Date()));

  const closeDesign = useCallback(() => setDesignOpen(false), []);

  const openDesign = useCallback(() => {
    setDesignPeriod(getNextSixteenthToFifteenth(new Date()));
    setDesignOpen(true);
  }, []);

  const modal = useMemo(() => {
    if (!designOpen) return null;
    return (
      <CalendarDesignModal
        periodStart={designPeriod.start}
        periodEnd={designPeriod.end}
        onClose={closeDesign}
      />
    );
  }, [designOpen, designPeriod.start, designPeriod.end, closeDesign]);

  return (
    <>
      <header className="section">
        <h2>Social Media Tracking</h2>
        <p className="muted">Content cadence from the 15th through the 15th. Design the following 16th–15th cycle in advance.</p>
      </header>

      <ContentCalendar onOpenDesign={openDesign} />

      <TodayPlatformChecklist />

      {modal}
    </>
  );
}

export default SocialMediaTrackingPage;
