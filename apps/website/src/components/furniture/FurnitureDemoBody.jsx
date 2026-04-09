import { FeaturedSection } from "./FeaturedSection";
import { PopularSection } from "./PopularSection";
import { StaffPickSection } from "./StaffPickSection";
import { BlogSection } from "./BlogSection";
import { NewsletterSection } from "./NewsletterSection";
import { estimatesAssets as a } from "../../figma/assets";
import {
  AD_ROWS,
  BATHROOM,
  BEDROOM_PRODUCTS,
  DINING_PRODUCTS,
  FOOTER,
  HOME_DECOR,
  LIVING_PRODUCTS,
  PRODUCT_TABS,
  TESTIMONIALS,
} from "../../data/furnitureDemo";

function TabRow() {
  return (
    <div className="est-furn-tabs" role="tablist" aria-label="Product filters">
      {PRODUCT_TABS.map((label, i) => (
        <button key={label} type="button" role="tab" aria-selected={i === 0} className={`est-furn-tabs__btn${i === 0 ? " est-furn-tabs__btn--active" : ""}`}>
          {label}
        </button>
      ))}
    </div>
  );
}

function ProductCard({ cat, title, price, was, sale }) {
  return (
    <article className="est-furn-pcard">
      <div className="est-furn-pcard__media">
        {sale ? <span className="est-furn-pcard__sale">{sale}</span> : null}
        <div className="est-furn-pcard__ph" aria-hidden />
      </div>
      <p className="est-furn-pcard__cat">{cat}</p>
      <h3 className="est-furn-pcard__title">{title}</h3>
      <div className="est-furn-pcard__row">
        <div className="est-furn-pcard__prices">
          {was ? <span className="est-furn-pcard__was">{was}</span> : null}
          <span className="est-furn-pcard__price">{price}</span>
        </div>
        <button type="button" className="est-furn-pcard__cart" aria-label="Add to cart">
          <img src={a.navCart} alt="" width={17} height={20} />
        </button>
      </div>
    </article>
  );
}

function ProductGridSection({ id, title, products, viewAllLabel = "View all products" }) {
  return (
    <section className="est-furn-block" id={id}>
      <div className="est-furn-block__head">
        <h2 className="est-furn-h2">{title}</h2>
        <TabRow />
      </div>
      <div className="est-furn-pgrid">
        {products.map((p, i) => (
          <ProductCard key={`${p.title}-${i}`} {...p} />
        ))}
      </div>
      <div className="est-furn-block__cta-wrap">
        <button type="button" className="est-furn-btn est-furn-btn--outline">
          {viewAllLabel}
        </button>
      </div>
    </section>
  );
}

function AdBanner({ item }) {
  const tone = `est-furn-ad--${item.tone}`;
  const body =
    item.titleLines?.map((line) => (
      <span key={line} className="est-furn-ad__line">
        {line}
      </span>
    )) ?? <span className="est-furn-ad__line est-furn-ad__line--big">{item.title}</span>;

  return (
    <div className={`est-furn-ad ${tone}`}>
      <div className="est-furn-ad__visual" aria-hidden />
      <div className="est-furn-ad__body">
        <div className="est-furn-ad__copy">{body}</div>
        <button type="button" className="est-furn-btn est-furn-btn--solid">
          {item.cta}
        </button>
      </div>
    </div>
  );
}

function AdRow({ pair }) {
  return (
    <div className="est-furn-adrow">
      {pair.map((item) => (
        <AdBanner key={item.key} item={item} />
      ))}
    </div>
  );
}

export function FurnitureDemoBody() {
  return (
    <>
      <FeaturedSection />

      <PopularSection />

      <div className="est-furn-wrap">
        <ProductGridSection id="shop" title="For Living Room" products={LIVING_PRODUCTS} />
      </div>
      <div className="est-furn-wrap">
        <AdRow pair={AD_ROWS[0]} />
      </div>
      <div className="est-furn-wrap">
        <ProductGridSection id="bedroom" title="For Bedroom" products={BEDROOM_PRODUCTS} />
      </div>
      <div className="est-furn-wrap">
        <AdRow pair={AD_ROWS[1]} />
      </div>
      <div className="est-furn-wrap">
        <ProductGridSection id="dining" title="Dining & Kitchen" products={DINING_PRODUCTS} viewAllLabel="View all product" />
      </div>
      <div className="est-furn-wrap">
        <AdRow pair={AD_ROWS[2]} />
      </div>

      <section className="est-furn-wrap est-furn-split" id="decor-bath" aria-label="Home decor and bathroom">
        <div className="est-furn-split__col">
          <h2 className="est-furn-h2">Home Decor</h2>
          <div className="est-furn-mini-grid">
            {HOME_DECOR.map((p, i) => (
              <article key={i} className="est-furn-mini">
                <div className="est-furn-mini__img" aria-hidden />
                <p className="est-furn-mini__cat">{p.cat}</p>
                <h3 className="est-furn-mini__title">{p.title}</h3>
                <p className="est-furn-mini__price">{p.price}</p>
              </article>
            ))}
          </div>
          <button type="button" className="est-furn-btn est-furn-btn--outline est-furn-split__btn">
            View all products
          </button>
        </div>
        <div className="est-furn-split__col">
          <h2 className="est-furn-h2">Bathroom</h2>
          <div className="est-furn-mini-grid">
            {BATHROOM.map((p, i) => (
              <article key={i} className="est-furn-mini">
                <div className="est-furn-mini__img" aria-hidden />
                <p className="est-furn-mini__cat">{p.cat}</p>
                <h3 className="est-furn-mini__title">{p.title}</h3>
                <p className="est-furn-mini__price">{p.price}</p>
              </article>
            ))}
          </div>
          <button type="button" className="est-furn-btn est-furn-btn--outline est-furn-split__btn">
            View all products
          </button>
        </div>
      </section>

      <div className="est-furn-wrap">
        <AdRow pair={AD_ROWS[3]} />
      </div>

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
