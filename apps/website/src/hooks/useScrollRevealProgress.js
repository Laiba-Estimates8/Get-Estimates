import { useCallback, useEffect, useRef, useState } from "react";

/**
 * Returns 0→1 as the observed element moves through the viewport while the user scrolls.
 * Listeners are attached to window, document, documentElement, and body (capture) because
 * overflow rules can make any of these the effective scroll target across browsers.
 */
export function useScrollRevealProgress() {
  const ref = useRef(null);
  const rafRef = useRef(0);
  const [progress, setProgress] = useState(0);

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

    /* Double rAF: first layout pass after paint (fonts, images, nested transforms). */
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

  return [ref, progress];
}
