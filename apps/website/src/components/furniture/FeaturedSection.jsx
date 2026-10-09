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
            <p className="est-furn-featured__resource">
              Planning a house in Lahore? Review the{" "}
              <a href="https://lda.gop.pk/" target="_blank" rel="noopener noreferrer">
                Lahore Development Authority building and zoning regulations
              </a>{" "}
              or the{" "}
              <a
                href="https://dhalahore.org/wp-content/uploads/2026/08/Updated-DHA-Const-Dev-Byelaws-2026.pdf"
                target="_blank"
                rel="noopener noreferrer"
              >
                DHA Lahore construction and development bylaws (PDF)
              </a>
              . For Lake City, contact the{" "}
              <a href="https://www.lakecitylahore.com/contact-us" target="_blank" rel="noopener noreferrer">
                Lake City office to request current building regulations
              </a>
              . Confirm the requirements for your plot with your architect before planning.
            </p>
          </div>
          <div className="est-furn-featured__stage">
            <div className="est-furn-featured__photo" role="img" aria-label="Front elevation examples">
              {(FEATURED.images ?? [FEATURED.image]).map((image, index) => (
                <img
                  key={image}
                  className="est-furn-featured__slide"
                  src={image}
                  alt={`${FEATURED.title} example ${index + 1}`}
                  width="1254"
                  height="1254"
                  loading="lazy"
                  fetchPriority="low"
                  decoding="async"
                  style={{ "--featured-slide-index": index }}
                />
              ))}
            </div>
          </div>
        </div>
      </section>
    </div>
  );
}
