import { useEffect, useState } from "react";
import { estimatesAssets as a } from "../../figma/assets";
import { FOOTER } from "../../data/furnitureDemo";
import { NewsletterSection } from "../furniture/NewsletterSection";

const HERO_TRUST = [
  { icon: "📰", name: "Room Ideas" },
  { icon: "✨", name: "Design Notes" },
  { icon: "🛋️", name: "Style Guides" },
  { icon: "📐", name: "Buying Tips" },
  { icon: "💡", name: "Fresh Reads" },
];

const FEATURED_STORY = {
  badge: "Editor's pick",
  image: "/hero-living-room.png",
  tag: "Living room",
  title: "How to build a calm, elevated living room with just a few thoughtful pieces",
  excerpt:
    "A practical guide to layering scale, texture, and storage so the room feels intentional without losing the relaxed, livable energy of home.",
  meta: "6 min read",
};

const STORIES = [
  {
    topic: "Living room",
    image: "/cat-living-room.png",
    tag: "Living room",
    title: "The sofa styling checklist that makes a room feel complete",
    excerpt:
      "Use scale, textiles, and lighting together so the centerpiece of the home feels finished from every angle.",
    meta: "5 min read",
    featured: true,
  },
  {
    topic: "Bedroom",
    image: "/cat-bedroom.png",
    tag: "Bedroom",
    title: "How to make a bedroom feel expensive without overfilling it",
    excerpt: "Pick a quiet palette, keep the furniture low and balanced, and let the textiles do the softening.",
    meta: "4 min read",
  },
  {
    topic: "Dining room",
    image: "/cat-dining-room.png",
    tag: "Dining room",
    title: "Dining room lighting rules that instantly make the space feel polished",
    excerpt: "A few practical spacing rules can make even a simple table setup look styled and welcoming.",
    meta: "3 min read",
  },
  {
    topic: "Office",
    image: "/cat-office.png",
    tag: "Office",
    title: "Designing a small home office that stays focused and comfortable",
    excerpt: "Choose a desk, chair, and storage rhythm that keeps the room productive but still relaxed.",
    meta: "4 min read",
  },
  {
    topic: "Outdoor",
    image: "/cat-outdoor.png",
    tag: "Outdoor",
    title: "Outdoor furniture that can handle real life and still look refined",
    excerpt: "The best outdoor setups balance durability, maintenance, and a softer residential feel.",
    meta: "5 min read",
  },
  {
    topic: "Entryway",
    image: "/cat-entryway.png",
    tag: "Entryway",
    title: "A calmer entryway starts with storage, light, and one strong focal point",
    excerpt: "A console, a mirror, and the right accents can make the whole home feel more organized.",
    meta: "3 min read",
  },
];

export function BlogPage() {
  const [scrolled, setScrolled] = useState(false);

  useEffect(() => {
    document.title = "Blog | Murad Furnihome";
    window.scrollTo(0, 0);

    const onScroll = () => {
      setScrolled(window.scrollY > 96);
    };

    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  const visibleStories = STORIES;

  return (
    <div className="estimates-page blog-page">
      <header className={`est-nav blog-page__nav${scrolled ? " est-nav--scrolled" : ""}`} aria-label="Blog navigation">
        <div className="est-nav__inner blog-page__nav-inner">
          <a href="/" className="est-nav__logo" aria-label="Back to home">
            <img src="/murad-furnihome-logo.png" alt="Murad Furnihome" width={156} height={40} />
          </a>

          <nav className="blog-page__nav-links" aria-label="Primary">
            <a href="/" className="est-nav__link">
              Home
            </a>
            <a href="#featured" className="est-nav__link">
              About
            </a>
            <a href="#stories" className="est-nav__link">
              Features
            </a>
            <a href="#stories" className="est-nav__link">
              Catalogue
            </a>
            <a href="#contact" className="est-nav__link">
              Contact
            </a>
          </nav>

          <div className="blog-page__nav-actions">
            <a href="#contact" className="est-nav__pill est-nav__pill--ghost">
              Contact sales
            </a>
            <a href="#stories" className="est-nav__pill est-nav__pill--solid">
              Get started
            </a>
          </div>
        </div>
      </header>

      <main className="blog-page__main">
        <section className="est-hero blog-page__hero" id="featured">
          <div className="blog-page__hero-media" aria-hidden="true">
            <video
              className="blog-page__hero-video"
              src="/hero-video.mp4"
              autoPlay
              muted
              loop
              playsInline
              preload="auto"
            />
            <div className="blog-page__hero-overlay" />
          </div>

          <div className="est-hero__container blog-page__hero-container">
            <div className="est-hero__content blog-page__hero-copy">
              <h1 className="est-hero__title blog-page__title" data-text="Design stories for every home">
                Design stories for every home
              </h1>
              <p className="est-hero__sub blog-page__lead">
                Explore room-by-room inspiration, styling advice, and buying guides that feel
                just as polished as the home page.
              </p>

              <div className="est-hero__cta-row blog-page__cta-row">
                <a href="#stories" className="est-hero__btn est-hero__btn--primary">
                  Browse stories
                </a>
                <a href="#newsletter" className="est-hero__btn est-hero__btn--ghost">
                  Join newsletter
                </a>
              </div>

              <div className="est-hero__trust blog-page__trust">
                <p className="est-hero__trust-label">Trusted by readers and homeowners</p>
                <div className="est-hero__trust-logos blog-page__trust-logos">
                  {HERO_TRUST.map((item) => (
                    <div key={item.name} className="est-hero__trust-logo">
                      <span className="est-hero__trust-logo-icon" aria-hidden="true">
                        {item.icon}
                      </span>
                      {item.name}
                    </div>
                  ))}
                </div>
              </div>
            </div>

            <div className="est-hero__logo blog-page__hero-logo">
              <img
                src="/murad-furnihome-logo.png"
                alt="Murad Furnihome"
                className="est-hero__logo-img"
              />
            </div>
          </div>

          <div className="est-hero__scroll" aria-hidden="true">
            <div className="est-hero__scroll-line" />
            <span>Scroll</span>
          </div>
        </section>

        <section className="blog-page__stories" id="stories">
          <div className="blog-page__stories-inner">
            <div className="blog-page__section-head">
              <p className="blog-page__section-kicker">Latest reads</p>
              <h2 className="blog-page__section-title">Fresh ideas for every corner of the home</h2>
              <p className="blog-page__section-sub">
                {visibleStories.length} {visibleStories.length === 1 ? "story" : "stories"} ready to explore.
              </p>
            </div>

            <div className="blog-page__grid">
              {visibleStories.map((story) => (
                <article
                  key={story.title}
                  className={`blog-page__card${story.featured ? " blog-page__card--featured" : ""}`}
                >
                  <div className="blog-page__card-media">
                    <img src={story.image} alt={story.title} />
                  </div>
                  <div className="blog-page__card-body">
                    <p className="blog-page__card-tag">{story.tag}</p>
                    <h3 className="blog-page__card-title">{story.title}</h3>
                    <p className="blog-page__card-excerpt">{story.excerpt}</p>
                    <div className="blog-page__card-foot">
                      <span className="blog-page__card-meta">{story.meta}</span>
                      <span className="blog-page__card-link">Read more</span>
                    </div>
                  </div>
                </article>
              ))}
            </div>
          </div>
        </section>

        <NewsletterSection />

        <footer className="est-furn-footer blog-page__footer" id="contact">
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
            <div className="est-furn-footer__bottom blog-page__footer-bottom">
              <div className="blog-page__footer-copy">
                <p className="est-furn-footer__copy">{FOOTER.copyright}</p>
                <div className="blog-page__footer-links">
                  <a href="/privacy-policy" className="blog-page__footer-link">
                    Privacy Policy
                  </a>
                  <a href="/terms-conditions" className="blog-page__footer-link">
                    Terms & Conditions
                  </a>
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
      </main>
    </div>
  );
}
