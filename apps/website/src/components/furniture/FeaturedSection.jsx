import { estimatesAssets as a } from "../../figma/assets";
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
        <button type="button" className="est-furn-featured__chev est-furn-featured__chev--left" aria-label="Previous">
          <img src={a.featuredChevron} alt="" width={48} height={48} />
        </button>
        <button type="button" className="est-furn-featured__chev est-furn-featured__chev--right" aria-label="Next">
          <img src={a.featuredChevron} alt="" width={48} height={48} style={{ transform: "rotate(180deg)" }} />
        </button>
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
            <div className="est-furn-featured__tooltip">
              <p className="est-furn-featured__tooltip-name">{FEATURED.tooltip.name}</p>
              <p className="est-furn-featured__tooltip-price">{FEATURED.tooltip.price}</p>
              <img className="est-furn-featured__tooltip-dot" src={a.featuredHotspotOuter} alt="" width={17} height={17} />
            </div>
            <img className="est-furn-featured__dot est-furn-featured__dot--a" src={a.featuredHotspotInner} alt="" width={17} height={17} />
            <img className="est-furn-featured__dot est-furn-featured__dot--b" src={a.featuredHotspotInner} alt="" width={17} height={17} />
            <img className="est-furn-featured__dot est-furn-featured__dot--c" src={a.featuredHotspotInner} alt="" width={17} height={17} />
            <img className="est-furn-featured__dot est-furn-featured__dot--d" src={a.featuredHotspotInner} alt="" width={17} height={17} />
          </div>
        </div>
      </section>
    </div>
  );
}
