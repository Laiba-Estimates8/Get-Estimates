import { useCallback, useEffect, useRef, useState } from "react";

/** Below this width, slide distance uses % of the element (not vw) so motion stays visible and doesn’t overshoot the viewport. */
const NARROW_SLIDE_MQ = "(max-width: 1024px)";

/**
 * Returns [ref, progress, slideUnit].
 * - progress: 0→1 from scroll position
 * - slideUnit: "vw" on wide screens (Figma-style), "%" on narrow (mobile/tablet) for reliable in-view animation
 */
export function useScrollRevealProgress() {
  const ref = useRef(null);
  const rafRef = useRef(0);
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
    rafRef.current = 0;
    const el = ref.current;
    if (!el) return;

    if (typeof window !== "undefined" && window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      setProgress(1);
      return;
    }

    const rect = el.getBoundingClientRect();
    const vh = window.innerHeight;
    const endLine = vh * 0.22;
    const denom = vh - endLine;
    if (denom <= 0) {
      setProgress(1);
      return;
    }

    let p = (vh - rect.top) / denom;
    p = Math.min(1, Math.max(0, p));
    setProgress(p);
  }, []);

  const schedule = useCallback(() => {
    if (rafRef.current) return;
    rafRef.current = requestAnimationFrame(compute);
  }, [compute]);

  useEffect(() => {
    const scrollOpts = { passive: true, capture: true };
    const targets = [
      window,
      document,
      document.documentElement,
      document.body,
    ].filter(Boolean);

    const attach = () => {
      for (const t of targets) {
        t.addEventListener("scroll", schedule, scrollOpts);
      }
      if (window.visualViewport) {
        window.visualViewport.addEventListener("scroll", schedule, scrollOpts);
        window.visualViewport.addEventListener("resize", schedule, scrollOpts);
      }
    };

    const detach = () => {
      for (const t of targets) {
        t.removeEventListener("scroll", schedule, scrollOpts);
      }
      if (window.visualViewport) {
        window.visualViewport.removeEventListener("scroll", schedule, scrollOpts);
        window.visualViewport.removeEventListener("resize", schedule, scrollOpts);
      }
    };

    attach();
    window.addEventListener("resize", schedule, { passive: true });

    requestAnimationFrame(() => {
      requestAnimationFrame(schedule);
    });
    schedule();

    return () => {
      detach();
      window.removeEventListener("resize", schedule, { passive: true });
      if (rafRef.current) {
        cancelAnimationFrame(rafRef.current);
        rafRef.current = 0;
      }
    };
  }, [schedule]);

  return [ref, progress, slideUnit];
}
