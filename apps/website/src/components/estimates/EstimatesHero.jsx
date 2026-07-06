const HERO_VIDEO = "/hero-video.mp4";
const HERO_POSTER = "/home-space-designer.jpg";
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
              viewBox="0 0 32 32"
              fill="none"
              aria-hidden="true"
            >
              <circle cx="16" cy="16" r="14" fill="#1B8CFF" />
              <circle cx="16" cy="16" r="14" fill="url(#appStoreIconGlow)" />
              <path
                d="M13.47 19.15h5.06M11.04 23.28l7.54-13.06M20.96 23.28 13.42 10.22"
                stroke="#FFFFFF"
                strokeWidth="1.9"
                strokeLinecap="round"
                strokeLinejoin="round"
              />
              <path
                d="M15.04 8.7c.43-.73 1.49-.73 1.92 0M8.96 20.08h14.08"
                stroke="#FFFFFF"
                strokeWidth="1.9"
                strokeLinecap="round"
              />
              <defs>
                <linearGradient id="appStoreIconGlow" x1="7" y1="5" x2="24" y2="27" gradientUnits="userSpaceOnUse">
                  <stop stopColor="#5BD1FF" />
                  <stop offset="0.48" stopColor="#157DF3" stopOpacity="0.18" />
                  <stop offset="1" stopColor="#064EB7" stopOpacity="0.72" />
                </linearGradient>
              </defs>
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
