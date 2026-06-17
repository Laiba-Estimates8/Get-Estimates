const HERO_VIDEO = "/hero-video.mp4";
const HERO_MOCKUP = new URL("../../assets/ios mockup.png", import.meta.url).href;
const APP_STORE_URL = "https://apps.apple.com/";
const GOOGLE_PLAY_URL = "https://play.google.com/store/apps";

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
          <h1 className="est-hero__title" data-text="Your home, beautifully furnished">
            Your home, beautifully furnished
          </h1>

          <p className="est-hero__sub">
            Discover curated collections of high-quality furniture designed to elevate
            your home. Get instant estimates, personalized recommendations, and 
            white-glove delivery service.
          </p>
        </div>

        <div className="est-hero__aside">
          <div className="est-hero__phone-wrap" aria-hidden="true">
            <div className="est-hero__phone-shadow" />
            <img className="est-hero__phone-image-asset" src={HERO_MOCKUP} alt="" />
          </div>

          <div className="est-hero__cta-row">
            <a
              href={APP_STORE_URL}
              target="_blank"
              rel="noreferrer"
              className="est-hero__btn est-hero__btn--primary"
            >
              Download on the App Store
            </a>
            <a
              href={GOOGLE_PLAY_URL}
              target="_blank"
              rel="noreferrer"
              className="est-hero__btn est-hero__btn--ghost"
            >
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
