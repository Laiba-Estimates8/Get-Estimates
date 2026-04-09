import { useCallback, useLayoutEffect, useRef, useState } from "react";

/**
 * Returns 0→1 as the observed element moves through the viewport while the user scrolls.
 * 0 = element below / entering; 1 = element far enough into view.
 * Pair with translateX in vw so panels start fully off-screen at the viewport edges (not % of element width).
 */
export function useScrollRevealProgress() {
  const ref = useRef(null);
  const rafRef = useRef(0);
  const [progress, setProgress] = useState(0);

  const compute = useCallback(() => {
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

  useLayoutEffect(() => {
    const schedule = () => {
      if (rafRef.current) return;
      rafRef.current = requestAnimationFrame(() => {
        rafRef.current = 0;
        compute();
      });
    };

    compute();

    window.addEventListener("scroll", schedule, { passive: true });
    window.addEventListener("resize", schedule, { passive: true });

    return () => {
      window.removeEventListener("scroll", schedule);
      window.removeEventListener("resize", schedule);
      if (rafRef.current) cancelAnimationFrame(rafRef.current);
    };
  }, [compute]);

  return [ref, progress];
}
