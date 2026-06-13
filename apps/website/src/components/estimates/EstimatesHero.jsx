const HERO_VIDEO = "/hero-video.mp4";

export function EstimatesHero() {
  return (
    <section className="est-hero" id="hero" aria-label="Hero">
      <div className="est-hero__media" aria-hidden="true">
        <video
          className="est-hero__video"
          src={HERO_VIDEO}
          autoPlay
          muted
          loop
          playsInline
          preload="auto"
        />
        <div className="est-hero__overlay" />
      </div>

      <div className="est-hero__container">
        <div className="est-hero__content">
          {/* App Icon */}
          {/* <div className="est-hero__icon" aria-hidden="true">
            🏡
          </div> */}

          {/* Title with shimmer effect */}
          <h1 className="est-hero__title" data-text="Your home, beautifully furnished">
            Your home, beautifully furnished
          </h1>

          {/* Subtitle */}
          <p className="est-hero__sub">
            Discover curated collections of high-quality furniture designed to elevate
            your home. Get instant estimates, personalized recommendations, and 
            white-glove delivery service.
          </p>

          {/* CTA Buttons */}
          <div className="est-hero__cta-row">
            <a href="#ways" className="est-hero__btn est-hero__btn--primary">
              Download on the App Store
            </a>
            <a href="#popular" className="est-hero__btn est-hero__btn--ghost">
              Get it on Google Play
            </a>
          </div>
        </div>
      </div>

      {/* Scroll Indicator */}
      <div className="est-hero__scroll" aria-hidden="true">
        <div className="est-hero__scroll-line" />
        <span>Scroll</span>
      </div>
    </section>
  );
}
