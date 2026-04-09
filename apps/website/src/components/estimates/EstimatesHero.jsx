import { estimatesAssets as a } from "../../figma/assets";

export function EstimatesHero() {
  return (
    <section className="est-hero" id="hero" aria-label="Featured">
      <article className="est-hero-card">
        <div className="est-hero-card__tint" aria-hidden />
        <div className="est-hero-card__body">
          <h1 className="est-hero-card__title">Discover Timeless Comfort and Style for Your Home</h1>
          <p className="est-hero-card__text">
            Explore our collection of high-quality, handcrafted furniture designed to elevate your living spaces.
          </p>
          <div className="est-hero-card__cta-row">
            <button type="button" className="est-hero-card__btn">
              Shop now
            </button>
            <img className="est-hero-card__pointer" src={a.heroPointer} alt="" width={34} height={34} />
          </div>
        </div>

        <div className="est-hero-card__tooltip">
          <p className="est-hero-card__tooltip-label">Dinning Table</p>
          <p className="est-hero-card__tooltip-price">$995.99</p>
          <img className="est-hero-card__tooltip-dot" src={a.heroHotspotOuter} alt="" width={17} height={17} />
        </div>
        <img className="est-hero-card__hotspot est-hero-card__hotspot--a" src={a.heroHotspotInner} alt="" width={17} height={17} />
      </article>
    </section>
  );
}
