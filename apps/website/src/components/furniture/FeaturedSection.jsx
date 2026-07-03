import { FEATURED } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

/** Slide in from the full right viewport edge (always vw — one viewport width off-screen at progress 0). */
export function FeaturedSection() {
  const [outerRef, progress] = useScrollRevealProgress({
    endLineRatio: 0.8,
    easing: 0.98,
  });
  const tx = (1 - progress) * 56;
  const motionStyle = {
    transform: `translateX(${tx}vw) translateY(${(1 - progress) * 10}px) scale(${0.968 + progress * 0.032}) rotate(${(1 - progress) * 0.42}deg)`,
    opacity: 0.4 + progress * 0.6,
    filter: `blur(${(1 - progress) * 2.4}px)`,
  };

  return (
    <div ref={outerRef} className="est-furn-featured-outer">
      <section
        className="est-furn-featured"
        id="featured"
        aria-labelledby="est-furn-featured-title"
        style={motionStyle}
      >
        <div
          className="est-furn-featured__inner"
          style={{ "--est-featured-image": `url("${FEATURED.image}")` }}
        >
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
