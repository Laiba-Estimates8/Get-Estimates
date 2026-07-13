import { useEffect, useRef } from "react";

const HERO_VIDEO = "/hero-video.mp4";
const HERO_POSTER = "/home-space-designer.jpg";
const HERO_VIDEO_PLAYBACK_RATE = 0.65;
const APP_STORE_URL = "https://apps.apple.com/";
const GOOGLE_PLAY_URL = "https://play.google.com/store/apps";
const APP_STORE_ICON = "/app-store-transparent.png";
const GOOGLE_PLAY_ICON = "/playstore.png";

export function EstimatesHero() {
  const videoRef = useRef(null);

  useEffect(() => {
    const video = videoRef.current;
    if (!video) return undefined;

    const slowVideo = () => {
      video.playbackRate = HERO_VIDEO_PLAYBACK_RATE;
    };

    slowVideo();
    video.addEventListener("loadedmetadata", slowVideo);

    return () => {
      video.removeEventListener("loadedmetadata", slowVideo);
    };
  }, []);

  return (
    <section className="est-hero" id="hero" aria-label="Hero">
      <div className="est-hero__media" aria-hidden="true">
        <video
          ref={videoRef}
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
            <img
              className="est-hero__btn-icon est-hero__btn-icon--app-store-image"
              src={APP_STORE_ICON}
              alt=""
              aria-hidden="true"
            />
            <span className="est-hero__btn-copy">
              <small>Get it on</small>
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
            <img
              className="est-hero__btn-icon est-hero__btn-icon--play-store-image"
              src={GOOGLE_PLAY_ICON}
              alt=""
              aria-hidden="true"
            />
            <span className="est-hero__btn-copy">
              <small>Download on</small>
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
