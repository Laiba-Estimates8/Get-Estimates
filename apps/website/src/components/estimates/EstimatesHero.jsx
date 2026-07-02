const HERO_VIDEO = "/hero-video.mp4";
const HERO_POSTER = "/home-doors-gate.jpg";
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
          poster={HERO_POSTER}
        />
        <div className="est-hero__overlay" />
      </div>

      <div className="est-hero__container">
        <div className="est-hero__content">
          <h1 className="est-hero__title" data-text="Luxury home ideas, priced clearly">
            Luxury home ideas, priced clearly
          </h1>

          <p className="est-hero__sub">
            Discover refined doors, wardrobes, railings, rooms, ceilings, and marble
            finishes. Build a beautiful shortlist, compare the right details, and move
            from inspiration to a clear estimate with confidence.
          </p>
        </div>

        <div className="est-hero__cta-row">
          <a
            href={APP_STORE_URL}
            target="_blank"
            rel="noreferrer"
            className="est-hero__btn est-hero__btn--primary"
            aria-label="Download on the App Store"
          >
            <svg
              className="est-hero__btn-icon"
              width="32"
              height="32"
              viewBox="0 0 24 24"
              fill="none"
              aria-hidden="true"
            >
              <path
                d="M15.18 12.71c.02 2.38 2.08 3.17 2.1 3.18-.02.06-.33 1.14-1.08 2.26-.65.97-1.33 1.94-2.39 1.96-1.04.02-1.38-.62-2.57-.62-1.19 0-1.57.6-2.55.64-1.02.04-1.79-1.03-2.45-2-.34-.49-1.21-1.73-1.24-3.33-.03-2.01 1.31-2.99 1.38-3.04.76-1.11 1.95-1.26 2.36-1.28 1-.1 1.95.67 2.55.67.6 0 1.72-.83 2.91-.71.5.02 1.89.2 2.79 1.52-.07.05-1.67.98-1.65 2.75ZM13.27 6.47c.54-.65.91-1.56.81-2.47-.78.03-1.72.52-2.28 1.17-.5.58-.94 1.5-.82 2.38.87.07 1.75-.44 2.29-1.08Z"
                fill="currentColor"
              />
            </svg>
            <span className="est-hero__btn-copy">
              <small>Download on the</small>
              <strong>App Store</strong>
            </span>
          </a>
          <a
            href={GOOGLE_PLAY_URL}
            target="_blank"
            rel="noreferrer"
            className="est-hero__btn est-hero__btn--ghost"
            aria-label="Get it on Google Play"
          >
            <svg
              className="est-hero__btn-icon"
              width="32"
              height="32"
              viewBox="0 0 24 24"
              fill="none"
              aria-hidden="true"
            >
              <path d="M3.76 2.24 13.9 12 3.76 21.76a1.62 1.62 0 0 1-.41-1.1V3.34c0-.43.15-.82.41-1.1Z" fill="#00D1FF"/>
              <path d="M17.3 15.95 6.38 22.1c-.41.23-.9.28-1.35.14L15.1 12l2.2 3.95Z" fill="#00E676"/>
              <path d="M17.3 8.05 15.1 12 5.03 1.76c.45-.14.94-.09 1.35.14L17.3 8.05Z" fill="#FFAB00"/>
              <path d="M20.64 10.12c.87.49.87 1.27 0 1.76l-3.34 1.88L14.89 12l2.41-1.76 3.34-.12Z" fill="#FF5252"/>
            </svg>
            <span className="est-hero__btn-copy">
              <small>Get it on</small>
              <strong>Google Play</strong>
            </span>
          </a>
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
