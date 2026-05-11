import { FeaturedSection } from "./FeaturedSection";
import { PopularSection } from "./PopularSection";
import { StaffPickSection } from "./StaffPickSection";
import { BlogSection } from "./BlogSection";
import { NewsletterSection } from "./NewsletterSection";
import { estimatesAssets as a } from "../../figma/assets";
import { FOOTER, TESTIMONIALS } from "../../data/furnitureDemo";

export function FurnitureDemoBody() {
  return (
    <>
      <FeaturedSection />

      <PopularSection />

      <StaffPickSection />

      <section className="est-furn-reviews" id="reviews" aria-labelledby="est-furn-reviews-title">
        <h2 id="est-furn-reviews-title" className="est-furn-h2 est-furn-h2--center">
          Customer reviews
        </h2>
        <div className="est-furn-reviews__grid">
          {TESTIMONIALS.map((t, i) => (
            <blockquote key={t.name} className="est-furn-quote">
              <div className="est-furn-quote__stars" aria-label="5 out of 5 stars">
                {[1, 2, 3, 4, 5].map((n) => (
                  <img key={n} src={a.testimonialStar} alt="" width={16} height={16} />
                ))}
              </div>
              <p className="est-furn-quote__text">{t.quote}</p>
              <footer className="est-furn-quote__foot">
                <img src={[a.testimonialAvatar1, a.testimonialAvatar2, a.testimonialAvatar3][i]} alt="" className="est-furn-quote__avatar" width={42} height={42} />
                <div>
                  <cite className="est-furn-quote__name">{t.name}</cite>
                  <p className="est-furn-quote__role">{t.role}</p>
                </div>
              </footer>
            </blockquote>
          ))}
        </div>
      </section>

      <div className="est-furn-blog-news-stack">
        <BlogSection />
        <NewsletterSection />
      </div>

      <footer className="est-furn-footer" id="footer">
        <div className="est-furn-footer__inner">
          <div className="est-furn-footer__brand">
            <div className="est-furn-footer__logo">
              <img src="/murad-furnihome-logo.png" alt="Murad Furnihome" className="est-furn-footer__logo-img" />
            </div>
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
            <p className="est-furn-footer__copy">{FOOTER.copyright}</p>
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
