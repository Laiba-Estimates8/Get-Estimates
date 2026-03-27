import { useState } from "react";

/* ── Figma assets (served from Figma MCP — expire in 7 days) ── */
const ASSETS = {
  /* Topbar social icons */
  instagram:    "https://www.figma.com/api/mcp/asset/febc1aee-6c2d-4282-a346-71c5cafaa938",
  facebook:     "https://www.figma.com/api/mcp/asset/3e63ae95-f0e6-4a68-a19f-657f9f7fc36d",
  twitter:      "https://www.figma.com/api/mcp/asset/d31bfd0f-9d43-4808-b78a-4a5215bda84f",

  /* Navbar */
  logo:         "https://www.figma.com/api/mcp/asset/a0c738b2-19f5-444a-846d-d6755e5b1030",
  searchIcon:   "https://www.figma.com/api/mcp/asset/4c86ff79-1d37-4931-9ba3-dff340913dc3",
  wishlistIcon: "https://www.figma.com/api/mcp/asset/23f5c98f-f9ab-45a4-9a14-d42e76dd6d93",
  userIcon:     "https://www.figma.com/api/mcp/asset/bb4effe2-711b-4484-ae60-53c043c17e59",
  cartIcon:     "https://www.figma.com/api/mcp/asset/ff1df34a-1bbb-4c0c-ab98-1a9e8cdde140",

  /* Footer logo pieces */
  muradText:    "https://www.figma.com/api/mcp/asset/046fa160-dcf0-4750-a34d-44cee32ec8ee",
  furnihome:    "https://www.figma.com/api/mcp/asset/e1a1f6cf-a182-49da-994f-20f13837cbda",

  /* Testimonial avatars */
  avatar1:      "https://www.figma.com/api/mcp/asset/a3142903-efe3-4cbd-a2d1-234ece9da53d",
  avatar2:      "https://www.figma.com/api/mcp/asset/2543cbd3-d904-43c6-8bb1-f9e9d8d9d1db",
  avatar3:      "https://www.figma.com/api/mcp/asset/de112bdf-7cc9-458a-90f8-13711445db0c",

  /* Star rating */
  star:         "https://www.figma.com/api/mcp/asset/bdb80d99-e1cc-4d80-bef3-828c15c9bfed",

  /* Payment icons */
  paypal:       "https://www.figma.com/api/mcp/asset/82fc8c28-36de-4526-aae8-1b18e0421bf4",
  applePay:     "https://www.figma.com/api/mcp/asset/60ed3cf8-55b3-4f02-a145-661962d7be53",
  visa:         "https://www.figma.com/api/mcp/asset/def8e71d-b96b-4ba4-8d47-a2067d8a8e4f",
  mastercard:   "https://www.figma.com/api/mcp/asset/82fc8c28-36de-4526-aae8-1b18e0421bf4",
  amex:         "https://www.figma.com/api/mcp/asset/e524e4b6-cade-4d1e-a417-7feb2618bc8b",
  discover:     "https://www.figma.com/api/mcp/asset/90ad5d46-7d93-4366-a38a-acb513f6ab0b",
};

/* ── Helper components ── */
function Stars() {
  return (
    <div className="testimonial-card__stars">
      {[1, 2, 3, 4, 5].map((i) => (
        <img key={i} src={ASSETS.star} alt="" width="16" height="16" />
      ))}
    </div>
  );
}

function CartBtn() {
  return (
    <button className="product-card__cart-btn" aria-label="Add to cart">
      <img src={ASSETS.cartIcon} alt="" />
    </button>
  );
}

function ProductCard({ name, cat, price, oldPrice, badge, label }) {
  return (
    <div className="product-card">
      {badge && <span className="product-card__badge">{badge}</span>}
      {label && <span className="product-card__label">{label}</span>}
      <div className="product-card__img" />
      <div className="product-card__body">
        <div className="product-card__info">
          <p className="product-card__cat">{cat}</p>
          <p className="product-card__name">{name}</p>
          <span className="product-card__price">{price}</span>
          {oldPrice && <span className="product-card__price--old">{oldPrice}</span>}
        </div>
        <CartBtn />
      </div>
    </div>
  );
}

/* ── Data ── */
const LIVING_ROOM_PRODUCTS = [
  { name: "Monaco 3-Seater Sofa",               cat: "Chair, living room",     price: "$39.99", label: "-35%" },
  { name: "TV cabinet with 6 drawers",           cat: "TV Stand, Cabinet",      price: "$399.99", oldPrice: "$599.99", badge: "-35%" },
  { name: "Green chair vintage style",           cat: "Chair, living room",     price: "$39.99" },
  { name: "Rustic chair",                        cat: "Chair, living room",     price: "$39.99" },
  { name: "Bamboo Cabinet for Living room",      cat: "Cabinet, living room",   price: "$39.99" },
  { name: "Sem Natural Wood Ribbed Glass TV Stand", cat: "Stand, Living room",  price: "$39.99" },
  { name: "Modern chair with Russian pattern",   cat: "Chair, living room",     price: "$39.99" },
  { name: "Cozy Swivel Chair",                   cat: "Chair, living room",     price: "$39.99", label: "-25%" },
];
const BEDROOM_PRODUCTS = [
  { name: "Classic iron bed, European style",    cat: "Bed, Bedroom",           price: "$39.99" },
  { name: "Modern Bed King Size",                cat: "Bed, Bedroom",           price: "$399.99", oldPrice: "$599.99" },
  { name: "Classic iron bed, European style",    cat: "Bed, Bedroom",           price: "$39.99" },
  { name: "Babette Sunset",                      cat: "Sofa, bedroom",          price: "$39.99" },
  { name: "Kisper King Size",                    cat: "Bed, Bedroom",           price: "$39.99" },
  { name: "Vancouver King Size",                 cat: "Bed, Bedroom",           price: "$39.99" },
  { name: "Millie Nightstand - Gray",            cat: "Nightstand, Bedroom",    price: "$39.99" },
  { name: "Simple Orange Pillows base",          cat: "Pillows, bedroom",       price: "$39.99" },
];
const DINING_PRODUCTS = [
  { name: "Monaco 3-Seater Sofa",               cat: "Chair, living room",     price: "$39.99" },
  { name: "TV cabinet with 6 drawers",           cat: "TV Stand, Cabinet",      price: "$399.99", oldPrice: "$599.99", badge: "-35%" },
  { name: "Green chair vintage style",           cat: "Chair, living room",     price: "$39.99" },
  { name: "Rustic chair",                        cat: "Chair, living room",     price: "$39.99" },
  { name: "Modern Bed",                          cat: "Bedroom",                price: "$39.99" },
  { name: "Double Line 10.5\" Dinner Plate",    cat: "Plate, dinning",         price: "$39.99" },
  { name: "Joyce Chen Bamboo Cutting Board",    cat: "Cutting Board",          price: "$39.99" },
  { name: "10 Strawberry Street Round Plate",   cat: "Round Plate",            price: "$39.99" },
];
const DEALS = [
  { name: "Monaco 3-Seater Sofa",    desc: "Deep, cushioned seating perfect for lounging or entertaining.", price: "$499.99", sold: 35, total: 45, badge: "-25%" },
  { name: "Aspen Extendable Dining Table", desc: "Easily extendable from 6 to 8 seats, ideal for various occasions.", price: "$599.99", sold: 35, total: 45, badge: "-35%" },
  { name: "Yankee Candle Balsam & Cedar", desc: "Classic 22oz Large Jar Single Wick Candle, Over 110 Hours of Burn Time.", price: "$19.99", sold: 35, total: 45, badge: "-35%" },
];
const CATEGORIES = [
  "Living Room Furniture", "Bedroom Furniture", "Dining Room Furniture",
  "Office Furniture", "Outdoor Furniture", "Entryway Furniture",
  "Vintage Furniture", "Home Décor", "Accessories",
  "Kids' Furniture", "Accent Furniture", "Miscellaneous",
];
const TESTIMONIALS = [
  {
    text: "\"I am not reviewing only the customer support but the overall theme, design & functions. I chose customer support because everything was super professional, responded & helped me with a couple of things extremely fast. Would recommend them from the bottom of my heart!\"",
    avatar: ASSETS.avatar1, name: "Jane Cooper", role: "Happy customer",
  },
  {
    text: "\"You have lots of templates to choose, and also customization of header, footer and popup! I have an issue during my personalization, and the author of the template helped me quickly and so well. Super recommended!!\"",
    avatar: ASSETS.avatar2, name: "thecreativesocietyie", role: "Happy customer",
  },
  {
    text: "\"The design of this theme is awesome! I had a couple of questions about configuring the settings and the team came in and helped resolve my issue. I definitely recommend this theme and team!\"",
    avatar: ASSETS.avatar3, name: "Leslie Alexander", role: "Happy customer",
  },
];
const ADS_TOP = [
  { color: "--warm", title: "Save 30% for Modern Chair only from $199.99", cta: "Get promotion" },
  { color: "--teal", title: "Sale 20% For Wood Cabinet only from $299.99", cta: "Get promotion" },
];
const ADS_MID = [
  { color: "--green", title: "For a warm winter — Sale 30% Pillows based", cta: "Get promotion" },
  { color: "--olive", title: "Sale off 20% For Wood Cabinet only from $299.99", cta: "Get promotion" },
];
const ADS_BOT = [
  { color: "--warm", title: "Happy Cooking — Sale 30% for Cutlery set from Germany", cta: "Shop now" },
  { color: "--teal", title: "Sale off 20% For Microwave Oven only from $199.99", cta: "Shop now" },
];
const STAFF_PICKS = ["Console Tables", "Throw Pillows & Blankets", "Lamps, Chandeliers"];
const FOOTER_LINKS = {
  Collections: ["Modern Farmhouse", "Mid-century modern", "Rustic", "Traditional", "California Casual", "Coastal"],
  "Top selling": ["Living Room", "Dinning Room", "Bed Room", "Kid's Furniture", "Home Decor"],
  "Quick links": ["Home", "About Us", "Shop", "Blog", "Contact"],
  Support: ["Help Center", "Terms of Services", "FAQ'S", "Refund Policy"],
};
const PAYMENT_ICONS = [
  { src: ASSETS.paypal,    alt: "PayPal" },
  { src: ASSETS.applePay,  alt: "Apple Pay" },
  { src: ASSETS.visa,      alt: "Visa" },
  { src: ASSETS.mastercard, alt: "Mastercard" },
  { src: ASSETS.amex,      alt: "Amex" },
  { src: ASSETS.discover,  alt: "Discover" },
];

/* ─────────────────────────────────────────
   MAIN COMPONENT
───────────────────────────────────────── */
export function LandingPage() {
  const [email, setEmail] = useState("");
  const [subscribed, setSubscribed] = useState(false);

  function handleSubscribe(e) {
    e.preventDefault();
    if (email.trim()) setSubscribed(true);
  }

  return (
    <div className="site">

      {/* ── 1. TOPBAR ── */}
      <div className="topbar" style={{ position: "relative" }}>
        <div className="topbar__left">
          <span>United States (USD) ▾</span>
          <span>English ▾</span>
        </div>
        <span className="topbar__center">FREE RETURNS &amp; 60 DAY RETURN WINDOW</span>
        <div className="topbar__right">
          <img src={ASSETS.facebook}  alt="Facebook"  className="topbar__icon" />
          <img src={ASSETS.twitter}   alt="Twitter"   className="topbar__icon" />
          <img src={ASSETS.instagram} alt="Instagram" className="topbar__icon" />
        </div>
      </div>

      {/* ── 2. NAVBAR ── */}
      <header className="nav">
        <div className="nav__inner">
          <div className="nav__logo">
            <img src={ASSETS.logo} alt="EST'MATES" />
          </div>

          <nav className="nav__links" aria-label="Primary">
            <a href="#hero"       className="nav__link--active-pill">Homepages</a>
            <a href="#categories">Pages</a>
            <a href="#categories">Collections</a>
            <a href="#living">Shop</a>
            <a href="#newsletter">Contact</a>
          </nav>

          <div className="nav__actions">
            <div className="nav__search">
              <img src={ASSETS.searchIcon} alt="" className="nav__action-icon" style={{ width: 14 }} />
              <span>Search products...</span>
            </div>
            <img src={ASSETS.wishlistIcon} alt="Wishlist" className="nav__action-icon" />
            <img src={ASSETS.userIcon}     alt="Account"  className="nav__action-icon" />
            <div className="nav__cart-wrap">
              <img src={ASSETS.cartIcon} alt="Cart" className="nav__action-icon" />
              <span className="nav__cart-badge">1</span>
            </div>
          </div>
        </div>
      </header>

      {/* ── 3. HERO ── */}
      <div id="hero" className="hero">
        <div className="hero__panel">
          <div className="hero__content">
            <h1 className="hero__title">Discover Timeless Comfort and Style for Your Home</h1>
            <p className="hero__sub">
              Explore our collection of high-quality, handcrafted furniture designed to elevate your living spaces.
            </p>
            <button className="btn-primary">Shop now</button>
          </div>
        </div>
        <div className="hero__panel hero__panel--right">
          <div className="hero__content">
            <h2 className="hero__title">Upgrade Your Space and Save Big</h2>
            <p className="hero__sub--sm">Up to <strong>50% Off Living Room Furniture</strong></p>
            <button className="btn-outline">Shop now</button>
          </div>
        </div>
      </div>

      {/* ── 4. GOOD DEAL TODAY ── */}
      <section id="deals" className="deals-section">
        <div style={{ maxWidth: "var(--max-w)", margin: "0 auto" }}>
          <h2 className="section-label">Good Deal Today</h2>
          <div className="deal-grid">
            {DEALS.map((d) => (
              <div key={d.name} className="deal-card">
                <span className="deal-card__badge">{d.badge}</span>
                <div className="deal-card__img" />
                <div className="deal-card__body">
                  <h3 className="deal-card__name">{d.name}</h3>
                  <p className="deal-card__desc">{d.desc}</p>
                  <div className="deal-card__price-row">
                    <span className="deal-card__from">from</span>
                    <span className="deal-card__price">{d.price}</span>
                  </div>
                  <div className="deal-card__progress-label">
                    <span>Sold {d.sold}/{d.total}</span>
                  </div>
                  <div className="deal-card__progress-bar">
                    <div className="deal-card__progress-fill" style={{ width: `${Math.round((d.sold / d.total) * 100)}%` }} />
                  </div>
                  <div className="deal-card__perks">
                    <span>✓ Free Deliver</span>
                    <span>✓ 5 Years Guarantee</span>
                    <span>✓ Return within 30 days</span>
                  </div>
                </div>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* ── 5. POPULAR CATEGORY ── */}
      <section id="categories" className="section">
        <h2 className="section-label section-label--center">Popular Category</h2>
        <div className="categories-grid">
          {CATEGORIES.map((c, i) => (
            <div key={c} className="category-item">
              <div className="category-item__img" style={{ background: `hsl(${(i * 31) % 360},18%,88%)`, aspectRatio: "1", borderRadius: "50%", width: "100%", display: "flex", alignItems: "center", justifyContent: "center", fontSize: 13, color: "#666", marginBottom: 8 }}>
                {c.charAt(0)}
              </div>
              <div className="category-item__name">{c}</div>
              <div className="category-item__count">(32)</div>
            </div>
          ))}
        </div>
      </section>

      {/* ── 6. FOR LIVING ROOM ── */}
      <section id="living" className="section" style={{ paddingTop: 0 }}>
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", flexWrap: "wrap", gap: 12 }}>
          <h2 className="section-label" style={{ margin: 0 }}>For Living Room</h2>
          <div className="tab-bar">
            {["New arrival", "Special Price", "Best Sellers", "Trend"].map((t, i) => (
              <button key={t} className={`tab-bar__item${i === 0 ? " tab-bar__item--active" : ""}`}>{t}</button>
            ))}
          </div>
        </div>
        <div className="product-grid">
          {LIVING_ROOM_PRODUCTS.map((p, i) => <ProductCard key={i} {...p} />)}
        </div>
        <div className="view-all-wrap">
          <button className="btn-primary">View all products</button>
        </div>
      </section>

      {/* ── 7. ADS BANNERS ROW 1 ── */}
      <div className="ads-row">
        {ADS_TOP.map((ad) => (
          <div key={ad.title} className={`ad-card ad-card--${ad.color.replace("--", "")}`}>
            <div className="ad-card__img" />
            <div className="ad-card__body">
              <h3 className="ad-card__title">{ad.title}</h3>
              <button className="btn-primary" style={{ minWidth: 0, width: 180, fontSize: 14 }}>{ad.cta}</button>
            </div>
          </div>
        ))}
      </div>

      {/* ── 8. FOR BEDROOM ── */}
      <section id="bedroom" className="section" style={{ paddingTop: 0 }}>
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", flexWrap: "wrap", gap: 12 }}>
          <h2 className="section-label" style={{ margin: 0 }}>For Bedroom</h2>
          <div className="tab-bar">
            {["New arrival", "Special Price", "Best Sellers", "Trend"].map((t, i) => (
              <button key={t} className={`tab-bar__item${i === 0 ? " tab-bar__item--active" : ""}`}>{t}</button>
            ))}
          </div>
        </div>
        <div className="product-grid">
          {BEDROOM_PRODUCTS.map((p, i) => <ProductCard key={i} {...p} />)}
        </div>
        <div className="view-all-wrap">
          <button className="btn-primary">View all products</button>
        </div>
      </section>

      {/* ── 9. ADS BANNERS ROW 2 ── */}
      <div className="ads-row">
        {ADS_MID.map((ad) => (
          <div key={ad.title} className={`ad-card ad-card--${ad.color.replace("--", "")}`}>
            <div className="ad-card__img" />
            <div className="ad-card__body">
              <h3 className="ad-card__title">{ad.title}</h3>
              <button className="btn-primary" style={{ minWidth: 0, width: 180, fontSize: 14 }}>{ad.cta}</button>
            </div>
          </div>
        ))}
      </div>

      {/* ── 10. DINING & KITCHEN ── */}
      <section id="dining" className="section" style={{ paddingTop: 0 }}>
        <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center", flexWrap: "wrap", gap: 12 }}>
          <h2 className="section-label" style={{ margin: 0 }}>Dining &amp; Kitchen</h2>
          <div className="tab-bar">
            {["New arrival", "Special Price", "Best Sellers", "Trend"].map((t, i) => (
              <button key={t} className={`tab-bar__item${i === 0 ? " tab-bar__item--active" : ""}`}>{t}</button>
            ))}
          </div>
        </div>
        <div className="product-grid">
          {DINING_PRODUCTS.map((p, i) => <ProductCard key={i} {...p} />)}
        </div>
        <div className="view-all-wrap">
          <button className="btn-primary">View all product</button>
        </div>
      </section>

      {/* ── 11. HOME DECOR + BATHROOM (side by side) ── */}
      <section className="section" style={{ paddingTop: 0 }}>
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 40 }}>
          <div>
            <h2 className="section-label">Home Decor</h2>
            <div className="product-grid product-grid--2col" style={{ gridTemplateColumns: "repeat(3,1fr)", gap: 12 }}>
              {["16x20 Poster Frame Walnut", "Aesthetic Decor Books", "Choi 23\" LED Table Lamp",
                "Ceramic Decorative Vase", "Nearly Natural Tuscan Urn", "Yankee Candle Balsam"].map((name) => (
                <div key={name} className="product-card">
                  <div className="product-card__img" style={{ aspectRatio: "1" }} />
                  <div className="product-card__body" style={{ flexDirection: "column", gap: 4 }}>
                    <p className="product-card__cat">Home Decor</p>
                    <p className="product-card__name" style={{ fontSize: 12, marginBottom: 2 }}>{name}</p>
                    <span className="product-card__price">$39.99</span>
                  </div>
                </div>
              ))}
            </div>
            <div className="view-all-wrap" style={{ justifyContent: "flex-start", marginTop: 16 }}>
              <button className="btn-primary" style={{ minWidth: 0, width: 180, fontSize: 14 }}>View all products</button>
            </div>
          </div>
          <div>
            <h2 className="section-label">Bathroom</h2>
            <div className="product-grid product-grid--2col" style={{ gridTemplateColumns: "repeat(3,1fr)", gap: 12 }}>
              {["Bathroom Faucets for Sink", "Sem Natural Wood TV Stand", "Barossa Shower Curtain",
                "Moen Gilcrest Mirror", "Zenna Home Medicine Cabinet", "Alaterre Vanity Cabinet"].map((name) => (
                <div key={name} className="product-card">
                  <div className="product-card__img" style={{ aspectRatio: "1" }} />
                  <div className="product-card__body" style={{ flexDirection: "column", gap: 4 }}>
                    <p className="product-card__cat">Bathroom</p>
                    <p className="product-card__name" style={{ fontSize: 12, marginBottom: 2 }}>{name}</p>
                    <span className="product-card__price">$39.99</span>
                  </div>
                </div>
              ))}
            </div>
            <div className="view-all-wrap" style={{ justifyContent: "flex-start", marginTop: 16 }}>
              <button className="btn-primary" style={{ minWidth: 0, width: 180, fontSize: 14 }}>View all products</button>
            </div>
          </div>
        </div>
      </section>

      {/* ── 12. ADS BANNERS ROW 3 ── */}
      <div className="ads-row">
        {ADS_BOT.map((ad) => (
          <div key={ad.title} className={`ad-card ad-card--${ad.color.replace("--", "")}`}>
            <div className="ad-card__img" />
            <div className="ad-card__body">
              <h3 className="ad-card__title">{ad.title}</h3>
              <button className="btn-primary" style={{ minWidth: 0, width: 180, fontSize: 14 }}>{ad.cta}</button>
            </div>
          </div>
        ))}
      </div>

      {/* ── 13. STAFF PICK ── */}
      <div style={{ maxWidth: "var(--max-w)", margin: "0 auto var(--gutter)", padding: "0 var(--gutter)", width: "100%" }}>
        <div className="staff-pick">
          <div className="staff-pick__label-col">
            <h2 className="staff-pick__title">Staff pick</h2>
          </div>
          <div className="staff-pick__cards">
            {STAFF_PICKS.map((name) => (
              <div key={name} className="staff-card">
                <div className="staff-card__img" />
                <div className="staff-card__name">{name}</div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* ── 14. CUSTOMER REVIEWS ── */}
      <div className="testimonials">
        <h2 className="section-label section-label--center">Customer reviews</h2>
        <div className="testimonial-grid">
          {TESTIMONIALS.map((t) => (
            <div key={t.name} className="testimonial-card">
              <Stars />
              <p className="testimonial-card__text">{t.text}</p>
              <div className="testimonial-card__reviewer">
                <img src={t.avatar} alt={t.name} className="testimonial-card__avatar" />
                <div>
                  <div className="testimonial-card__name">{t.name}</div>
                  <div className="testimonial-card__role">{t.role}</div>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* ── 15. NEWSLETTER ── */}
      <section id="newsletter" className="newsletter section--full">
        <div className="newsletter__inner">
          <h2 className="newsletter__title">Join our mailing list</h2>
          <p className="newsletter__sub">Subscribe today and Get 10% off your first purchase</p>
          {subscribed ? (
            <p style={{ color: "#fff", fontWeight: 700 }}>🎉 You're subscribed!</p>
          ) : (
            <form className="newsletter__form" onSubmit={handleSubscribe}>
              <input
                className="newsletter__input"
                type="email"
                placeholder="Email address"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
              />
              <button className="newsletter__btn" type="submit">Subscribe</button>
            </form>
          )}
          <div className="newsletter__socials">
            <img src={ASSETS.facebook}  alt="Facebook"  />
            <img src={ASSETS.twitter}   alt="Twitter"   />
            <img src={ASSETS.instagram} alt="Instagram" />
          </div>
        </div>
      </section>

      {/* ── 16. FOOTER ── */}
      <footer className="footer">
        <div className="footer__top">
          <div className="footer__logo-wrap">
            <img src={ASSETS.muradText} alt="Murad" className="footer__logo-img" />
            <hr className="footer__logo-rule" />
            <img src={ASSETS.furnihome} alt="Furnihome" className="footer__logo-img footer__logo-img--sub" />
            <hr className="footer__logo-rule" />
            <div className="footer__socials">
              <img src={ASSETS.facebook}  alt="Facebook"  />
              <img src={ASSETS.twitter}   alt="Twitter"   />
              <img src={ASSETS.instagram} alt="Instagram" />
            </div>
          </div>

          <div className="footer__cols">
            {Object.entries(FOOTER_LINKS).map(([title, links]) => (
              <div key={title} className="footer__col">
                <h3 className="footer__col-title">{title}</h3>
                <ul>
                  {links.map((link) => (
                    <li key={link}><a href="#">{link}</a></li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
        </div>

        <div className="footer__bottom">
          <span className="footer__copy">© Copyright, Murad 2025. Designed by LA</span>
          <div className="footer__payments">
            {PAYMENT_ICONS.map(({ src, alt }) => (
              <img key={alt} src={src} alt={alt} />
            ))}
          </div>
        </div>
      </footer>

    </div>
  );
}
