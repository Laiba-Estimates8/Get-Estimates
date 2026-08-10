import { useCallback, useEffect, useRef, useState } from "react";

/** Below this width, slide distance uses % of the element (not vw) so motion stays visible and doesn’t overshoot the viewport. */
const NARROW_SLIDE_MQ = "(max-width: 1024px)";

/**
 * Returns [ref, progress, slideUnit].
 * - progress: eased 0→1 based on scroll position
 * - slideUnit: "vw" on wide screens (Figma-style), "%" on narrow (mobile/tablet)
 */
export function useScrollRevealProgress(options = {}) {
  const { endLineRatio = 0.22 } = options;
  const ref = useRef(null);
  const scheduleFrameRef = useRef(0);
  const [progress, setProgress] = useState(0);
  const [slideUnit, setSlideUnit] = useState(
    () => (typeof window !== "undefined" && window.matchMedia(NARROW_SLIDE_MQ).matches ? "%" : "vw"),
  );

  useEffect(() => {
    const mq = window.matchMedia(NARROW_SLIDE_MQ);
    const sync = () => setSlideUnit(mq.matches ? "%" : "vw");
    sync();
    mq.addEventListener("change", sync);
    return () => mq.removeEventListener("change", sync);
  }, []);

  const compute = useCallback(() => {
    const el = ref.current;
    if (!el) return;

    if (typeof window !== "undefined" && window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      setProgress(1);
      return;
    }

    const rect = el.getBoundingClientRect();
    const vh = window.innerHeight;
    const endLine = vh * endLineRatio;
    const denom = vh - endLine;
    if (denom <= 0) {
      setProgress(1);
      return;
    }

    let p = (vh - rect.top) / denom;
    p = Math.min(1, Math.max(0, p));
    setProgress((current) => (Math.abs(current - p) < 0.001 ? current : p));
  }, [endLineRatio]);

  const schedule = useCallback(() => {
    if (scheduleFrameRef.current) return;
    scheduleFrameRef.current = requestAnimationFrame(() => {
      scheduleFrameRef.current = 0;
      compute();
    });
  }, [compute]);

  useEffect(() => {
    // Ignore nested carousel and panel scroll events; reveal progress follows page scroll only.
    const scrollOpts = { passive: true };
    window.addEventListener("scroll", schedule, scrollOpts);
    window.addEventListener("resize", schedule, { passive: true });
    window.visualViewport?.addEventListener("resize", schedule, { passive: true });

    requestAnimationFrame(() => {
      requestAnimationFrame(schedule);
    });
    schedule();

    return () => {
      window.removeEventListener("scroll", schedule, scrollOpts);
      window.removeEventListener("resize", schedule, { passive: true });
      window.visualViewport?.removeEventListener("resize", schedule, { passive: true });
      if (scheduleFrameRef.current) {
        cancelAnimationFrame(scheduleFrameRef.current);
        scheduleFrameRef.current = 0;
      }
    };
  }, [schedule]);

  return [ref, progress, slideUnit];
}
