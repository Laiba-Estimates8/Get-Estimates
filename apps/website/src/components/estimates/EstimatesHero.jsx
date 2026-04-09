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
          </div>
        </div>
      </article>
    </section>
  );
}
