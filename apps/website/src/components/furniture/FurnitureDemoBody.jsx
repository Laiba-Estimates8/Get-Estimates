import { WaysSection } from "./WaysSection";
import { FeatureRowsSection } from "./FeatureRowsSection";
import { FeaturedSection } from "./FeaturedSection";
import { PopularSection } from "./PopularSection";
import { StaffPickSection } from "./StaffPickSection";
import { BlogSection } from "./BlogSection";
import { FinalCtaSection } from "./FinalCtaSection";
import { ContactSection } from "./ContactSection";
import { FaqSection } from "./FaqSection";
import { FooterLinkList } from "./FooterLinkList";
import { FOOTER, FOOTER_LINKS, TESTIMONIALS } from "../../data/furnitureDemo";

const REVIEW_AVATAR_BACKGROUNDS = ["#d8f3dc", "#ece1cb", "#dfe7f2", "#f4dfdf", "#e4ead8"];
const REVIEW_AVATARS = ["👩", "🧑", "👨", "👱", "👩‍🦱"];
const REVIEW_TRACK = [...TESTIMONIALS, ...TESTIMONIALS, ...TESTIMONIALS];

function renderRatingStars(rating = 5) {
  return [1, 2, 3, 4, 5].map((star) => {
    const fill = Math.max(0, Math.min(1, rating - star + 1));
    return (
      <span
        key={star}
        className="est-review__star"
        aria-hidden="true"
        style={{ "--star-fill": fill }}
      >
        ★
      </span>
    );
  });
}

export function FurnitureDemoBody() {
  return (
    <>
      <PopularSection />

      <WaysSection />

      <FeatureRowsSection />
      
      <FeaturedSection />

      <StaffPickSection />

      <section className="est-reviews" id="reviews" aria-labelledby="est-reviews-title">
        <div className="est-reviews__head">
          <span className="est-reviews__kicker">Customer reviews</span>
          <h2 id="est-reviews-title" className="est-reviews__title">
            Loved by homeowners
          </h2>
        </div>
        <div className="est-reviews__viewport" aria-label="Sliding customer reviews">
          <div className="est-reviews__track">
            {REVIEW_TRACK.map((t, i) => (
              <blockquote key={`${t.name}-${i}`} className="est-review">
                <div className="est-review__stars" aria-label={`${t.rating} out of 5 stars`}>
                  {renderRatingStars(t.rating)}
                </div>
                <p className="est-review__text">{t.quote}</p>
                <footer className="est-review__foot">
                  <div
                    className="est-review__avatar"
                    aria-hidden="true"
                    style={{
                      background: REVIEW_AVATAR_BACKGROUNDS[i % REVIEW_AVATAR_BACKGROUNDS.length],
                    }}
                  >
                    {REVIEW_AVATARS[i % REVIEW_AVATARS.length]}
                  </div>
                  <div>
                    <cite className="est-review__name">{t.name}</cite>
                    <p className="est-review__role">{t.role}</p>
                  </div>
                </footer>
              </blockquote>
            ))}
          </div>
        </div>
      </section>
      
      <FinalCtaSection />

      <ContactSection />

      <BlogSection />

      <FaqSection />

      <footer className="est-furn-footer" id="footer">
        <div className="est-furn-footer__inner">
          <div className="est-furn-footer__brand">
            <div className="est-furn-footer__logo">
              <img src="/get-estimates-logo-white.png?v=1" alt="Get Estimates" className="est-furn-footer__logo-img" />
            </div>
            <p className="est-furn-footer__tagline">
              {FOOTER.tagline}
            </p>
            <div className="est-furn-footer__social">
              <a
                href="https://www.facebook.com/getestimates.pk/"
                aria-label="Facebook"
                target="_blank"
                rel="noopener noreferrer"
              >
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M22 12.06C22 6.5 17.52 2 12 2S2 6.5 2 12.06c0 5 3.66 9.15 8.44 9.94v-7.03H7.9v-2.91h2.54V9.85c0-2.52 1.49-3.91 3.78-3.91 1.1 0 2.24.2 2.24.2v2.47h-1.26c-1.24 0-1.63.78-1.63 1.57v1.88h2.78l-.44 2.91h-2.34V22c4.78-.79 8.44-4.94 8.44-9.94z" />
                </svg>
              </a>
              <a href="https://x.com/getestimates" aria-label="X" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M18.24 2.25h3.31l-7.23 8.26 8.5 11.24h-6.65l-5.21-6.82-5.97 6.82H1.68l7.73-8.84L1.25 2.25h6.82l4.71 6.23 5.46-6.23zm-1.16 17.52h1.83L7.01 4.13H5.04l12.04 15.64z" />
                </svg>
              </a>
              <a
                href="https://www.instagram.com/getestimates.pk/"
                aria-label="Instagram"
                target="_blank"
                rel="noopener noreferrer"
              >
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M12 2.16c3.2 0 3.58.01 4.85.07 1.17.05 1.8.25 2.23.41.56.22.96.48 1.38.9.42.42.68.82.9 1.38.16.42.36 1.06.41 2.23.06 1.27.07 1.65.07 4.85s-.01 3.58-.07 4.85c-.05 1.17-.25 1.8-.41 2.23-.22.56-.48.96-.9 1.38-.42.42-.82.68-1.38.9-.42.16-1.06.36-2.23.41-1.27.06-1.65.07-4.85.07s-3.58-.01-4.85-.07c-1.17-.05-1.8-.25-2.23-.41a3.72 3.72 0 01-1.38-.9 3.72 3.72 0 01-.9-1.38c-.16-.42-.36-1.06-.41-2.23-.06-1.27-.07-1.65-.07-4.85s.01-3.58.07-4.85c.05-1.17.25-1.8.41-2.23.22-.56.48-.96.9-1.38.42-.42.82-.68 1.38-.9.42-.16 1.06-.36 2.23-.41C8.42 2.17 8.8 2.16 12 2.16zm0 3.68a6.16 6.16 0 100 12.32 6.16 6.16 0 000-12.32zm0 10.16a4 4 0 110-8 4 4 0 010 8zm6.41-10.4a1.44 1.44 0 11-2.88 0 1.44 1.44 0 012.88 0z" />
                </svg>
              </a>
            </div>
          </div>
          <div className="est-furn-footer__cols">
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Collections</h3>
              <FooterLinkList label="Footer collections" links={FOOTER_LINKS.collections} />
            </div>
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Top selling</h3>
              <FooterLinkList label="Top-selling inspiration" links={FOOTER_LINKS.topSelling} />
            </div>
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Quick links</h3>
              <FooterLinkList label="Footer quick links" links={FOOTER_LINKS.quickLinks} />
            </div>
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Support</h3>
              <FooterLinkList label="Footer support" links={FOOTER_LINKS.support} />
            </div>
          </div>
          

          <div className="est-furn-footer__rule" />
          <div className="est-furn-footer__bottom">
            <div className="est-furn-footer__bottom-left">
              <p className="est-furn-footer__copy">{FOOTER.copyright}</p>
              <div className="est-furn-footer__legal">
                <a href="/inspiration-gallery/" className="est-furn-footer__legal-link">Inspiration Gallery</a>
                <span className="est-furn-footer__legal-divider">•</span>
                <a href="/privacy-policy" className="est-furn-footer__legal-link">Privacy Policy</a>
                <span className="est-furn-footer__legal-divider">•</span>
                <a href="/terms-conditions" className="est-furn-footer__legal-link">Terms & Conditions</a>
              </div>
            </div>
            <div className="est-furn-footer__social est-furn-footer__social--row">
              <a
                href="https://www.instagram.com/getestimates.pk/"
                aria-label="Instagram"
                target="_blank"
                rel="noopener noreferrer"
              >
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M12 2.16c3.2 0 3.58.01 4.85.07 1.17.05 1.8.25 2.23.41.56.22.96.48 1.38.9.42.42.68.82.9 1.38.16.42.36 1.06.41 2.23.06 1.27.07 1.65.07 4.85s-.01 3.58-.07 4.85c-.05 1.17-.25 1.8-.41 2.23-.22.56-.48.96-.9 1.38-.42.42-.82.68-1.38.9-.42.16-1.06.36-2.23.41-1.27.06-1.65.07-4.85.07s-3.58-.01-4.85-.07c-1.17-.05-1.8-.25-2.23-.41a3.72 3.72 0 01-1.38-.9 3.72 3.72 0 01-.9-1.38c-.16-.42-.36-1.06-.41-2.23-.06-1.27-.07-1.65-.07-4.85s.01-3.58.07-4.85c.05-1.17.25-1.8.41-2.23.22-.56.48-.96.9-1.38.42-.42.82-.68 1.38-.9.42-.16 1.06-.36 2.23-.41C8.42 2.17 8.8 2.16 12 2.16zm0 3.68a6.16 6.16 0 100 12.32 6.16 6.16 0 000-12.32zm0 10.16a4 4 0 110-8 4 4 0 010 8zm6.41-10.4a1.44 1.44 0 11-2.88 0 1.44 1.44 0 012.88 0z" />
                </svg>
              </a>
              <a href="https://www.threads.net/@getestimates.pk" aria-label="Threads" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path
                    d="M16.6 10.4c-.15-3.66-2.08-5.72-5.36-5.72-3.45 0-5.81 2.3-5.81 5.62 0 3.17 2.2 5.37 5.35 5.37 2.35 0 3.84-1.19 4.27-3.22.98.32 1.55.97 1.55 1.94 0 1.49-1.3 2.56-3.11 2.56-1.38 0-2.46-.44-3.18-1.31"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="1.9"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                  <path
                    d="M14.9 11.96c0-1.92-1.26-3.25-3.16-3.25-1.72 0-2.92 1.08-2.92 2.63 0 1.43.99 2.38 2.52 2.38 2.19 0 3.56-1.29 3.56-3.53 0-.08 0-.15 0-.23"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="1.9"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  />
                </svg>
              </a>
              <a href="https://x.com/getestimates" aria-label="X" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M18.24 2.25h3.31l-7.23 8.26 8.5 11.24h-6.65l-5.21-6.82-5.97 6.82H1.68l7.73-8.84L1.25 2.25h6.82l4.71 6.23 5.46-6.23zm-1.16 17.52h1.83L7.01 4.13H5.04l12.04 15.64z" />
                </svg>
              </a>
              <a href="https://www.snapchat.com/add/getestimates.pk" aria-label="Snapchat" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M12 2.4c2.66 0 4.82 2.12 4.82 4.73 0 1.15-.21 1.93-.21 2.92 0 .48.14.92.43 1.28.36.44.97.73 1.71.82.33.04.51.4.31.67-.44.59-1.1 1.02-1.98 1.28-.11.03-.17.15-.13.26.14.41.45 1.2.76 1.53.12.13.04.34-.14.36-.94.11-1.67-.21-2.22-.53-.16-.1-.37-.11-.55-.04-.76.29-1.58.43-2.42.43-.84 0-1.66-.15-2.42-.43-.18-.07-.39-.05-.55.04-.55.33-1.28.64-2.22.53-.18-.02-.26-.23-.14-.36.31-.33.62-1.12.76-1.53.04-.11-.02-.23-.13-.26-.88-.27-1.55-.7-1.98-1.28-.2-.27-.02-.63.31-.67.74-.09 1.35-.38 1.71-.82.29-.36.43-.8.43-1.28 0-.99-.21-1.77-.21-2.92 0-2.61 2.16-4.73 4.82-4.73Z" />
                </svg>
              </a>
              <a href="https://www.tiktok.com/@getestimates" aria-label="TikTok" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M16.6 5.82a4.28 4.28 0 01-1.05-2.82h-3.2v12.7a2.59 2.59 0 01-2.58 2.5 2.59 2.59 0 01-2.59-2.58A2.59 2.59 0 019.77 13c.27 0 .54.04.79.12V9.85a5.8 5.8 0 00-.79-.05A5.79 5.79 0 004 15.62a5.79 5.79 0 005.77 5.78 5.79 5.79 0 005.78-5.78V9.01a7.45 7.45 0 004.35 1.39V7.2a4.3 4.3 0 01-3.3-1.38z" />
                </svg>
              </a>
              <a href="https://www.google.com/search?q=get+estimates" aria-label="Google" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M21.35 11.1H12v3.83h5.35c-.23 1.4-.96 2.58-2.04 3.37v2.8h3.3c1.93-1.78 3.04-4.4 3.04-7.51 0-.7-.06-1.37-.18-2.02z" />
                  <path d="M12 22c2.76 0 5.07-.92 6.76-2.49l-3.3-2.56c-.92.62-2.1.98-3.46.98-2.66 0-4.92-1.8-5.73-4.22H2.86v2.65A10 10 0 0012 22z" />
                  <path d="M6.27 13.71a6.01 6.01 0 010-3.82V7.24H2.86a10 10 0 000 9.12l3.41-2.65z" />
                  <path d="M12 5.96c1.5 0 2.85.52 3.91 1.53l2.93-2.93C17.06 2.92 14.75 2 12 2A10 10 0 002.86 7.24l3.41 2.65C7.08 7.76 9.34 5.96 12 5.96z" />
                </svg>
              </a>
              <a href="mailto:safi.operationskhirki@gmail.com" aria-label="Email" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M22 6.2c0-1.21-.99-2.2-2.2-2.2H4.2C2.99 4 2 4.99 2 6.2v11.6C2 19.01 2.99 20 4.2 20h15.6c1.21 0 2.2-.99 2.2-2.2V6.2zM19.8 6L12 11.42 4.2 6h15.6zM4 18V8.04l8 5.57 8-5.57V18H4z" />
                </svg>
              </a>
              <a href="https://discord.gg/getestimates" aria-label="Discord" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M19.54 5.34A16.1 16.1 0 0015.5 4.1l-.2.4a13.5 13.5 0 014 2.03 13.6 13.6 0 00-11.6 0 13.5 13.5 0 014-2.03l-.2-.4A16.1 16.1 0 004.46 5.34C2.04 8.93 1.39 12.43 1.71 15.88A16.25 16.25 0 006.66 18.4l.4-.55a9.7 9.7 0 01-1.86-.9c.16-.11.3-.23.45-.34a11.6 11.6 0 009.9 0c.15.12.29.23.45.34-.6.36-1.22.66-1.87.9l.4.55a16.2 16.2 0 004.96-2.52c.38-4-.66-7.46-2.74-10.54zM8.5 14c-.78 0-1.42-.72-1.42-1.6 0-.88.63-1.6 1.42-1.6.79 0 1.43.72 1.42 1.6 0 .88-.64 1.6-1.42 1.6zm7 0c-.78 0-1.42-.72-1.42-1.6 0-.88.63-1.6 1.42-1.6.79 0 1.43.72 1.42 1.6 0 .88-.63 1.6-1.42 1.6z" />
                </svg>
              </a>
              <a href="https://www.youtube.com/@getestimates" aria-label="YouTube" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M23.5 6.5a3 3 0 00-2.1-2.12C19.55 3.9 12 3.9 12 3.9s-7.55 0-9.4.48A3 3 0 00.5 6.5C0 8.36 0 12 0 12s0 3.64.5 5.5a3 3 0 002.1 2.12c1.85.48 9.4.48 9.4.48s7.55 0 9.4-.48a3 3 0 002.1-2.12C24 15.64 24 12 24 12s0-3.64-.5-5.5zM9.6 15.57V8.43L15.8 12l-6.2 3.57z" />
                </svg>
              </a>
              <a href="https://www.linkedin.com/company/getestimates" aria-label="LinkedIn" target="_blank" rel="noopener noreferrer">
                <svg viewBox="0 0 24 24" aria-hidden="true">
                  <path d="M20.45 20.45h-3.56v-5.57c0-1.33-.02-3.04-1.85-3.04-1.85 0-2.13 1.45-2.13 2.94v5.67H9.35V9h3.42v1.56h.05c.48-.9 1.64-1.85 3.37-1.85 3.6 0 4.27 2.37 4.27 5.46v6.28zM5.34 7.43a2.07 2.07 0 110-4.14 2.07 2.07 0 010 4.14zm1.78 13.02H3.55V9h3.57v11.45zM22.22 0H1.77C.79 0 0 .77 0 1.73v20.54C0 23.22.79 24 1.77 24h20.45c.98 0 1.78-.78 1.78-1.73V1.73C24 .77 23.2 0 22.22 0z" />
                </svg>
              </a>
            </div>
          </div>
        </div>
      </footer>
    </>
  );
}
