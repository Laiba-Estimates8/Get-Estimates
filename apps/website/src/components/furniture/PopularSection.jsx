import { POPULAR_CATEGORIES } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

/** Slide in from the left viewport edge (use vw so offset is not limited by element width). */
export function PopularSection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress();
  const tx = -(1 - progress) * 100;

  return (
    <div ref={outerRef} className="est-furn-popular-outer">
      <section className="est-furn-popular" id="popular" aria-labelledby="est-furn-popular-title">
        <div className="est-furn-popular__inner" style={{ transform: `translateX(${tx}${slideUnit})` }}>
          <h2 id="est-furn-popular-title" className="est-furn-h2 est-furn-h2--center">
            Popular Category
          </h2>
          <div className="est-furn-popular__grid">
            {POPULAR_CATEGORIES.map((c) => (
              <a key={c.name} href="#popular" className={`est-furn-cat est-furn-cat--${c.variant}`}>
                <div className="est-furn-cat__media" aria-hidden />
                <span className="est-furn-cat__name">{c.name}</span>
                <span className="est-furn-cat__count">{c.count}</span>
              </a>
            ))}
          </div>
        </div>
      </section>
    </div>
  );
}
