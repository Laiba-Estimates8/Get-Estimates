import { FEATURED } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

/** Slide in from the full right viewport edge (always vw — one viewport width off-screen at progress 0). */
export function FeaturedSection() {
  const [outerRef, progress] = useScrollRevealProgress();
  const tx = (1 - progress) * 100;

  return (
    <div ref={outerRef} className="est-furn-featured-outer">
      <section
        className="est-furn-featured"
        id="featured"
        aria-labelledby="est-furn-featured-title"
        style={{ transform: `translateX(${tx}vw)` }}
      >
        <div className="est-furn-featured__inner">
          <div className="est-furn-featured__copy">
            <p className="est-furn-kicker est-furn-featured__kicker">{FEATURED.kicker}</p>
            <h2 id="est-furn-featured-title" className="est-furn-featured__title">
              {FEATURED.title}
            </h2>
            <p className="est-furn-featured__body">{FEATURED.body}</p>
            <button type="button" className="est-furn-featured__cta">
              {FEATURED.cta}
            </button>
          </div>
          <div className="est-furn-featured__stage">
            <div className="est-furn-featured__photo" aria-hidden />
          </div>
        </div>
      </section>
    </div>
  );
}
