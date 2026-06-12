import { WaysSection } from "./WaysSection";
import { FeatureRowsSection } from "./FeatureRowsSection";
import { FeaturedSection } from "./FeaturedSection";
import { PopularSection } from "./PopularSection";
import { StaffPickSection } from "./StaffPickSection";
import { BlogSection } from "./BlogSection";
import { FinalCtaSection } from "./FinalCtaSection";
import { ContactSection } from "./ContactSection";
import { estimatesAssets as a } from "../../figma/assets";
import { FOOTER, TESTIMONIALS } from "../../data/furnitureDemo";

export function FurnitureDemoBody() {
  return (
    <>
      <WaysSection />
      
      <FeatureRowsSection />
      
      <FeaturedSection />

      <PopularSection />

      <StaffPickSection />

      <section className="est-reviews" id="reviews" aria-labelledby="est-reviews-title">
        <div className="est-reviews__head">
          <span className="est-reviews__kicker">Customer reviews</span>
          <h2 id="est-reviews-title" className="est-reviews__title">
            Loved by homeowners
          </h2>
        </div>
        <div className="est-reviews__grid">
          {TESTIMONIALS.map((t, i) => (
            <blockquote key={t.name} className="est-review">
              <div className="est-review__stars" aria-label="5 out of 5 stars">
                {[1, 2, 3, 4, 5].map((n) => (
                  <span key={n} className="est-review__star" aria-hidden="true">★</span>
                ))}
              </div>
              <p className="est-review__text">{t.quote}</p>
              <footer className="est-review__foot">
                <div
                  className="est-review__avatar"
                  aria-hidden="true"
                  style={{
                    background: ["#d8f3dc", "#ece1cb", "#dfe7f2"][i],
                  }}
                >
                  {["👩", "🧑", "👨"][i]}
                </div>
                <div>
                  <cite className="est-review__name">{t.name}</cite>
                  <p className="est-review__role">{t.role}</p>
                </div>
              </footer>
            </blockquote>
          ))}
        </div>
      </section>
      
      <FinalCtaSection />

      <ContactSection />

      <BlogSection />

      <footer className="est-furn-footer" id="footer">
        <div className="est-furn-footer__inner">
          <div className="est-furn-footer__brand">
            <div className="est-furn-footer__logo">
              <img src="/murad-furnihome-logo.png" alt="Murad Furnihome" className="est-furn-footer__logo-img" />
            </div>
            <p className="est-furn-footer__tagline">
              Elegant furniture, clear estimates, and white-glove delivery for rooms that feel thoughtfully finished.
            </p>
            <div className="est-furn-footer__social">
              <a
                href="https://www.facebook.com/getestimates.pk/"
                aria-label="Facebook"
                target="_blank"
                rel="noopener noreferrer"
              >
                <img src={a.footerFacebook} alt="" width={7} height={11} />
              </a>
              <a href="https://x.com/getestimates" aria-label="X" target="_blank" rel="noopener noreferrer">
                <img src={a.footerTwitter} alt="" width={12} height={11} />
              </a>
              <a
                href="https://www.instagram.com/getestimates.pk/"
                aria-label="Instagram"
                target="_blank"
                rel="noopener noreferrer"
              >
                <img src={a.footerInstagram} alt="" width={12} height={11} />
              </a>
            </div>
          </div>
          <div className="est-furn-footer__cols">
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Collections</h3>
              <p className="est-furn-footer__text">{FOOTER.collections}</p>
            </div>
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Top selling</h3>
              <p className="est-furn-footer__text">{FOOTER.topSelling}</p>
            </div>
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Quick links</h3>
              <p className="est-furn-footer__text">{FOOTER.quickLinks}</p>
            </div>
            <div className="est-furn-footer__col">
              <h3 className="est-furn-footer__h">Support</h3>
              <p className="est-furn-footer__text">{FOOTER.support}</p>
            </div>
          </div>
          

          <div className="est-furn-footer__rule" />
          <div className="est-furn-footer__bottom">
            <div className="est-furn-footer__bottom-left">
              <p className="est-furn-footer__copy">{FOOTER.copyright}</p>
              <div className="est-furn-footer__legal">
                <a href="/privacy-policy" className="est-furn-footer__legal-link">Privacy Policy</a>
                <span className="est-furn-footer__legal-divider">•</span>
                <a href="/terms-conditions" className="est-furn-footer__legal-link">Terms & Conditions</a>
              </div>
            </div>
            <div className="est-furn-footer__pay">
              <img src={a.payPaypal} alt="" width={29} height={29} />
              <img src={a.payApple} alt="" width={29} height={29} />
              <img src={a.payVisa} alt="" width={29} height={29} />
              <img src={a.payMastercard} alt="" width={29} height={29} />
              <img src={a.payAmex} alt="" width={29} height={29} />
              <img src={a.payDiscover} alt="" width={29} height={29} />
            </div>
          </div>
        </div>
      </footer>
    </>
  );
}
