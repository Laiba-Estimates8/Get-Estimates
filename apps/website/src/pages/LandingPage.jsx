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
    <div className="flex gap-1 mb-4">
      {[1, 2, 3, 4, 5].map((i) => (
        <img key={i} src={ASSETS.star} alt="" width="16" height="16" />
      ))}
    </div>
  );
}

function CartBtn() {
  return (
    <button
      className="w-[35px] h-[35px] rounded-full bg-[var(--neutral-4)] border-0 flex items-center justify-center shrink-0 transition-colors hover:bg-[var(--brand)]"
      aria-label="Add to cart"
    >
      <img src={ASSETS.cartIcon} alt="" className="w-4 h-4 invert" />
    </button>
  );
}

function ProductCard({ name, cat, price, oldPrice, badge, label }) {
  return (
    <div className="bg-[var(--card-bg)] rounded-[var(--r-md)] overflow-hidden relative transition-shadow hover:shadow-[var(--shadow-card)]">
      {badge && (
        <span className="absolute top-3 right-3 w-[50px] h-[50px] rounded-full bg-[var(--sale-badge)] text-white text-[var(--text-base)] font-bold flex items-center justify-center z-[2]">
          {badge}
        </span>
      )}
      {label && (
        <span className="absolute top-[10px] left-[10px] bg-[var(--brand)] text-white text-[11px] font-bold px-2 py-[2px] rounded z-[2]">
          {label}
        </span>
      )}
      <div className="w-full aspect-[309/340] bg-[var(--bg-section)]" />
      <div className="p-[10px_8px_12px] flex items-start justify-between gap-2">
        <div className="flex-1">
          <p className="text-[9px] text-[var(--neutral-2)] m-0 mb-[3px]">{cat}</p>
          <p className="text-[var(--text-base)] font-semibold text-[var(--neutral-4)] m-0 mb-1 leading-[1.3]">
            {name}
          </p>
          <span className="text-[var(--text-md)] font-bold text-[var(--neutral-4)]">{price}</span>
          {oldPrice && (
            <span className="text-[var(--text-base)] text-[var(--neutral-2)] line-through ml-[6px]">
              {oldPrice}
            </span>
          )}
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

  function adBodyBgClass(color) {
    switch (color) {
      case "--warm":
        return "bg-[#f9f1e8]";
      case "--teal":
        return "bg-[#eaf5f3]";
      case "--green":
        return "bg-[#eef2e8]";
      case "--olive":
        return "bg-[#f2f0e8]";
      default:
        return "bg-white";
    }
  }

  return (
    <div className="min-h-screen flex flex-col">

      {/* ── 1. TOPBAR ── */}
      <div className="relative h-10 flex items-center justify-between bg-[var(--topbar-bg)] text-[var(--topbar-text)] px-[var(--gutter)]">
        <div className="flex gap-5 text-[var(--text-xs)] text-[var(--neutral-1)]">
          <span>United States (USD) ▾</span>
          <span>English ▾</span>
        </div>
        <span className="absolute left-1/2 -translate-x-1/2 text-[var(--text-xs)] font-normal tracking-[0.55px] uppercase whitespace-nowrap">
          FREE RETURNS &amp; 60 DAY RETURN WINDOW
        </span>
        <div className="flex gap-[10px] items-center">
          <img src={ASSETS.facebook} alt="Facebook" className="w-[14px] h-[14px] object-contain" />
          <img src={ASSETS.twitter} alt="Twitter" className="w-[14px] h-[14px] object-contain" />
          <img src={ASSETS.instagram} alt="Instagram" className="w-[14px] h-[14px] object-contain" />
        </div>
      </div>

      {/* ── 2. NAVBAR ── */}
      <header className="sticky top-0 z-[100] bg-[var(--bg)] border-b border-[var(--border)]">
        <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] h-[83px] flex items-center justify-between gap-6">
          <div>
            <img src={ASSETS.logo} alt="EST'MATES" className="h-[50px] object-contain" />
          </div>

          <nav className="hidden md:flex gap-10 text-[var(--text-base)] font-semibold" aria-label="Primary">
            <a href="#hero" className="bg-[var(--brand)] text-[var(--neutral-1)] px-4 py-[6px] rounded-[5px]">
              Homepages
            </a>
            <a href="#categories" className="text-[var(--neutral-4)] hover:text-[var(--brand)] transition-colors">
              Pages
            </a>
            <a href="#categories" className="text-[var(--neutral-4)] hover:text-[var(--brand)] transition-colors">
              Collections
            </a>
            <a href="#living" className="text-[var(--neutral-4)] hover:text-[var(--brand)] transition-colors">
              Shop
            </a>
            <a href="#newsletter" className="text-[var(--neutral-4)] hover:text-[var(--brand)] transition-colors">
              Contact
            </a>
          </nav>

          <div className="flex items-center gap-4">
            <div className="hidden lg:flex items-center gap-[6px] border border-[var(--neutral-2)] rounded-full px-3 py-[5px] text-[10px] text-[var(--neutral-3)] w-[161px]">
              <img src={ASSETS.searchIcon} alt="" className="w-[14px] h-[14px] opacity-60" />
              <span>Search products...</span>
            </div>
            <img src={ASSETS.wishlistIcon} alt="Wishlist" className="w-[22px] h-[22px] object-contain cursor-pointer" />
            <img src={ASSETS.userIcon} alt="Account" className="w-[22px] h-[22px] object-contain cursor-pointer" />
            <div className="relative">
              <img src={ASSETS.cartIcon} alt="Cart" className="w-[22px] h-[22px] object-contain cursor-pointer" />
              <span className="absolute -top-1 -right-[6px] bg-[var(--brand)] text-white text-[9px] font-bold w-[14px] h-[14px] rounded-full flex items-center justify-center">
                1
              </span>
            </div>
          </div>
        </div>
      </header>

      {/* ── 3. HERO ── */}
      <div
        id="hero"
        className="bg-[var(--bg)] pt-[18px] px-[var(--gutter)] max-w-[var(--max-w)] mx-auto grid grid-cols-1 lg:grid-cols-2 gap-[10px]"
      >
        <div className="relative overflow-hidden rounded-[var(--r-lg)] min-h-[360px] lg:min-h-[569px] p-10 flex flex-col justify-end bg-[var(--hero-bg)]">
          <div className="relative z-[1] max-w-[440px]">
            <h1 className="text-[var(--text-3xl)] font-semibold text-[var(--neutral-1)] leading-[1.3] m-0 mb-4">
              Discover Timeless Comfort and Style for Your Home
            </h1>
            <p className="text-[var(--text-md)] font-normal text-[var(--neutral-1)] leading-[1.6] m-0 mb-4">
              Explore our collection of high-quality, handcrafted furniture designed to elevate your living spaces.
            </p>
            <button className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[var(--text-md)] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] min-w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap">
              Shop now
            </button>
          </div>
          <div className="pointer-events-none absolute inset-0 rounded-[inherit] bg-[linear-gradient(226deg,rgba(23,23,23,0)_35%,rgb(23,23,23)_105%)]" />
        </div>
        <div className="relative overflow-hidden rounded-[var(--r-lg)] min-h-[360px] lg:min-h-[569px] p-10 flex flex-col justify-end bg-[var(--hero-bg)]">
          <div className="relative z-[1] max-w-[440px]">
            <h2 className="text-[var(--text-3xl)] font-semibold text-[var(--neutral-1)] leading-[1.3] m-0 mb-4">
              Upgrade Your Space and Save Big
            </h2>
            <p className="text-[var(--text-md)] font-bold text-[var(--neutral-1)] m-0 mb-5">
              Up to <strong>50% Off Living Room Furniture</strong>
            </p>
            <button className="inline-flex items-center justify-center bg-[rgba(255,255,255,.10)] text-[var(--neutral-1)] text-[var(--text-md)] font-bold border border-[var(--neutral-1)] rounded-[var(--r-pill)] h-[50px] px-[30px] min-w-[180px] whitespace-nowrap">
              Shop now
            </button>
          </div>
          <div className="pointer-events-none absolute inset-0 rounded-[inherit] bg-[linear-gradient(235deg,rgba(23,23,23,0)_21%,rgb(23,23,23)_104%)]" />
        </div>
      </div>

      {/* ── 4. GOOD DEAL TODAY ── */}
      <section id="deals" className="bg-[var(--bg-section)] py-10 px-[var(--gutter)]">
        <div className="max-w-[var(--max-w)] mx-auto">
          <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 mb-6 tracking-[-.3px]">
            Good Deal Today
          </h2>
          <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 mt-5">
            {DEALS.map((d) => (
              <div key={d.name} className="bg-[var(--card-bg)] rounded-[var(--r-md)] overflow-hidden relative">
                <span className="absolute top-3 right-3 w-[58px] h-[58px] rounded-full bg-[var(--sale-badge)] text-white text-[15px] font-bold flex items-center justify-center z-[2]">
                  {d.badge}
                </span>
                <div className="w-full aspect-[411/291] bg-[var(--border)]" />
                <div className="p-4">
                  <h3 className="text-[15px] font-semibold m-0 mb-[6px]">{d.name}</h3>
                  <p className="text-[var(--text-sm)] text-[var(--neutral-2)] m-0 mb-[10px] leading-[1.55]">
                    {d.desc}
                  </p>
                  <div className="flex items-baseline gap-2 mb-1">
                    <span className="text-[var(--text-xs)] text-[var(--neutral-2)]">from</span>
                    <span className="text-[var(--text-lg)] font-bold text-[var(--neutral-4)]">{d.price}</span>
                  </div>
                  <div className="text-[var(--text-xs)] text-[var(--neutral-2)] flex justify-end mb-1">
                    <span>
                      Sold {d.sold}/{d.total}
                    </span>
                  </div>
                  <div className="h-[10px] bg-[var(--border)] rounded-[10px] overflow-hidden">
                    <div
                      className="h-full bg-[var(--brand)] rounded-[10px]"
                      style={{ width: `${Math.round((d.sold / d.total) * 100)}%` }}
                    />
                  </div>
                  <div className="flex gap-3 mt-2 text-[8px] text-[var(--neutral-2)]">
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
      <section id="categories" className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] py-12">
        <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 mb-6 tracking-[-.3px] text-center">
          Popular Category
        </h2>
        <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-4 mt-5">
          {CATEGORIES.map((c, i) => (
            <div key={c} className="text-center">
              <div
                className="w-full aspect-square rounded-full flex items-center justify-center text-[13px] text-[#666] mb-2 border-[3px] border-transparent transition-colors hover:border-[var(--brand)]"
                style={{ background: `hsl(${(i * 31) % 360},18%,88%)` }}
              >
                {c.charAt(0)}
              </div>
              <div className="text-[var(--text-sm)] font-medium text-[var(--neutral-4)]">{c}</div>
              <div className="text-[var(--text-sm)] text-[var(--neutral-2)]">(32)</div>
            </div>
          ))}
        </div>
      </section>

      {/* ── 6. FOR LIVING ROOM ── */}
      <section id="living" className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12">
        <div className="flex justify-between items-center flex-wrap gap-3">
          <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 tracking-[-.3px]">
            For Living Room
          </h2>
          <div className="flex gap-2">
            {["New arrival", "Special Price", "Best Sellers", "Trend"].map((t, i) => (
              <button
                key={t}
                className={[
                  "border border-[var(--border)] bg-[var(--bg)] rounded-[var(--r-pill)] px-5 py-2 text-[var(--text-base)] font-semibold text-[var(--neutral-4)] cursor-pointer transition-colors",
                  i === 0 ? "bg-[var(--neutral-4)] text-[var(--neutral-1)] border-[var(--neutral-4)]" : "hover:bg-[var(--neutral-4)] hover:text-[var(--neutral-1)] hover:border-[var(--neutral-4)]",
                ].join(" ")}
              >
                {t}
              </button>
            ))}
          </div>
        </div>
        <div className="grid grid-cols-1 lg:grid-cols-2 xl:grid-cols-4 gap-5 mt-5">
          {LIVING_ROOM_PRODUCTS.map((p, i) => <ProductCard key={i} {...p} />)}
        </div>
        <div className="flex justify-center mt-7">
          <button className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[var(--text-md)] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] min-w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap">
            View all products
          </button>
        </div>
      </section>

      {/* ── 7. ADS BANNERS ROW 1 ── */}
      <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12 grid grid-cols-1 lg:grid-cols-2 gap-5">
        {ADS_TOP.map((ad) => (
          <div
            key={ad.title}
            className="rounded-[var(--r-lg)] overflow-hidden grid grid-cols-[290px_1fr] min-h-[240px] relative"
          >
            <div className="w-full h-full bg-[var(--hero-bg)]" />
            <div className={["p-6 flex flex-col justify-center gap-4", adBodyBgClass(ad.color)].join(" ")}>
              <h3 className="text-[var(--text-xl)] font-bold text-[var(--neutral-4)] leading-[1.3] m-0">
                {ad.title}
              </h3>
              <button
                className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[14px] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap"
                style={{ minWidth: 0 }}
              >
                {ad.cta}
              </button>
            </div>
          </div>
        ))}
      </div>

      {/* ── 8. FOR BEDROOM ── */}
      <section id="bedroom" className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12">
        <div className="flex justify-between items-center flex-wrap gap-3">
          <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 tracking-[-.3px]">
            For Bedroom
          </h2>
          <div className="flex gap-2">
            {["New arrival", "Special Price", "Best Sellers", "Trend"].map((t, i) => (
              <button
                key={t}
                className={[
                  "border border-[var(--border)] bg-[var(--bg)] rounded-[var(--r-pill)] px-5 py-2 text-[var(--text-base)] font-semibold text-[var(--neutral-4)] cursor-pointer transition-colors",
                  i === 0 ? "bg-[var(--neutral-4)] text-[var(--neutral-1)] border-[var(--neutral-4)]" : "hover:bg-[var(--neutral-4)] hover:text-[var(--neutral-1)] hover:border-[var(--neutral-4)]",
                ].join(" ")}
              >
                {t}
              </button>
            ))}
          </div>
        </div>
        <div className="grid grid-cols-1 lg:grid-cols-2 xl:grid-cols-4 gap-5 mt-5">
          {BEDROOM_PRODUCTS.map((p, i) => <ProductCard key={i} {...p} />)}
        </div>
        <div className="flex justify-center mt-7">
          <button className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[var(--text-md)] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] min-w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap">
            View all products
          </button>
        </div>
      </section>

      {/* ── 9. ADS BANNERS ROW 2 ── */}
      <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12 grid grid-cols-1 lg:grid-cols-2 gap-5">
        {ADS_MID.map((ad) => (
          <div
            key={ad.title}
            className="rounded-[var(--r-lg)] overflow-hidden grid grid-cols-[290px_1fr] min-h-[240px] relative"
          >
            <div className="w-full h-full bg-[var(--hero-bg)]" />
            <div className={["p-6 flex flex-col justify-center gap-4", adBodyBgClass(ad.color)].join(" ")}>
              <h3 className="text-[var(--text-xl)] font-bold text-[var(--neutral-4)] leading-[1.3] m-0">
                {ad.title}
              </h3>
              <button
                className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[14px] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap"
                style={{ minWidth: 0 }}
              >
                {ad.cta}
              </button>
            </div>
          </div>
        ))}
      </div>

      {/* ── 10. DINING & KITCHEN ── */}
      <section id="dining" className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12">
        <div className="flex justify-between items-center flex-wrap gap-3">
          <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 tracking-[-.3px]">
            Dining &amp; Kitchen
          </h2>
          <div className="flex gap-2">
            {["New arrival", "Special Price", "Best Sellers", "Trend"].map((t, i) => (
              <button
                key={t}
                className={[
                  "border border-[var(--border)] bg-[var(--bg)] rounded-[var(--r-pill)] px-5 py-2 text-[var(--text-base)] font-semibold text-[var(--neutral-4)] cursor-pointer transition-colors",
                  i === 0 ? "bg-[var(--neutral-4)] text-[var(--neutral-1)] border-[var(--neutral-4)]" : "hover:bg-[var(--neutral-4)] hover:text-[var(--neutral-1)] hover:border-[var(--neutral-4)]",
                ].join(" ")}
              >
                {t}
              </button>
            ))}
          </div>
        </div>
        <div className="grid grid-cols-1 lg:grid-cols-2 xl:grid-cols-4 gap-5 mt-5">
          {DINING_PRODUCTS.map((p, i) => <ProductCard key={i} {...p} />)}
        </div>
        <div className="flex justify-center mt-7">
          <button className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[var(--text-md)] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] min-w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap">
            View all product
          </button>
        </div>
      </section>

      {/* ── 11. HOME DECOR + BATHROOM (side by side) ── */}
      <section className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12">
        <div className="grid grid-cols-1 lg:grid-cols-2 gap-10">
          <div>
            <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 mb-6 tracking-[-.3px]">
              Home Decor
            </h2>
            <div className="grid grid-cols-2 sm:grid-cols-3 gap-3">
              {["16x20 Poster Frame Walnut", "Aesthetic Decor Books", "Choi 23\" LED Table Lamp",
                "Ceramic Decorative Vase", "Nearly Natural Tuscan Urn", "Yankee Candle Balsam"].map((name) => (
                <div
                  key={name}
                  className="bg-[var(--card-bg)] rounded-[var(--r-md)] overflow-hidden relative transition-shadow hover:shadow-[var(--shadow-card)]"
                >
                  <div className="w-full aspect-square bg-[var(--bg-section)]" />
                  <div className="p-[10px_8px_12px] flex flex-col gap-1">
                    <p className="text-[9px] text-[var(--neutral-2)] m-0">Home Decor</p>
                    <p className="text-[12px] font-semibold text-[var(--neutral-4)] m-0 leading-[1.3]">
                      {name}
                    </p>
                    <span className="text-[var(--text-md)] font-bold text-[var(--neutral-4)]">$39.99</span>
                  </div>
                </div>
              ))}
            </div>
            <div className="flex justify-start mt-4">
              <button
                className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[14px] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap"
                style={{ minWidth: 0 }}
              >
                View all products
              </button>
            </div>
          </div>
          <div>
            <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 mb-6 tracking-[-.3px]">
              Bathroom
            </h2>
            <div className="grid grid-cols-2 sm:grid-cols-3 gap-3">
              {["Bathroom Faucets for Sink", "Sem Natural Wood TV Stand", "Barossa Shower Curtain",
                "Moen Gilcrest Mirror", "Zenna Home Medicine Cabinet", "Alaterre Vanity Cabinet"].map((name) => (
                <div
                  key={name}
                  className="bg-[var(--card-bg)] rounded-[var(--r-md)] overflow-hidden relative transition-shadow hover:shadow-[var(--shadow-card)]"
                >
                  <div className="w-full aspect-square bg-[var(--bg-section)]" />
                  <div className="p-[10px_8px_12px] flex flex-col gap-1">
                    <p className="text-[9px] text-[var(--neutral-2)] m-0">Bathroom</p>
                    <p className="text-[12px] font-semibold text-[var(--neutral-4)] m-0 leading-[1.3]">
                      {name}
                    </p>
                    <span className="text-[var(--text-md)] font-bold text-[var(--neutral-4)]">$39.99</span>
                  </div>
                </div>
              ))}
            </div>
            <div className="flex justify-start mt-4">
              <button
                className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[14px] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap"
                style={{ minWidth: 0 }}
              >
                View all products
              </button>
            </div>
          </div>
        </div>
      </section>

      {/* ── 12. ADS BANNERS ROW 3 ── */}
      <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] pb-12 grid grid-cols-1 lg:grid-cols-2 gap-5">
        {ADS_BOT.map((ad) => (
          <div
            key={ad.title}
            className="rounded-[var(--r-lg)] overflow-hidden grid grid-cols-[290px_1fr] min-h-[240px] relative"
          >
            <div className="w-full h-full bg-[var(--hero-bg)]" />
            <div className={["p-6 flex flex-col justify-center gap-4", adBodyBgClass(ad.color)].join(" ")}>
              <h3 className="text-[var(--text-xl)] font-bold text-[var(--neutral-4)] leading-[1.3] m-0">
                {ad.title}
              </h3>
              <button
                className="inline-flex items-center justify-center bg-[var(--brand)] text-[var(--neutral-1)] text-[14px] font-bold rounded-[var(--r-pill)] h-[50px] px-[30px] w-[180px] transition-colors hover:bg-[var(--brand-hover)] whitespace-nowrap"
                style={{ minWidth: 0 }}
              >
                {ad.cta}
              </button>
            </div>
          </div>
        ))}
      </div>

      {/* ── 13. STAFF PICK ── */}
      <div className="max-w-[var(--max-w)] mx-auto mb-[var(--gutter)] px-[var(--gutter)] w-full">
        <div className="bg-[var(--bg-section)] rounded-[var(--r-xl)] overflow-hidden grid grid-cols-1 lg:grid-cols-[220px_1fr] min-h-[527px]">
          <div className="flex items-center p-12">
            <h2
              className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0"
              style={{ writingMode: "vertical-rl", transform: "rotate(180deg)" }}
            >
              Staff pick
            </h2>
          </div>
          <div className="grid grid-cols-1 md:grid-cols-3 gap-4 p-[40px] pt-[40px] pb-[40px] pr-[40px] lg:pl-0">
            {STAFF_PICKS.map((name) => (
              <div key={name} className="rounded-[var(--r-md)] overflow-hidden bg-[var(--card-bg)]">
                <div className="w-full aspect-[287/370] bg-[var(--border)]" />
                <div className="px-3 py-[10px] text-[var(--text-sm)] font-medium text-[var(--neutral-3)]">
                  {name}
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* ── 14. CUSTOMER REVIEWS ── */}
      <div className="max-w-[var(--max-w)] mx-auto px-[var(--gutter)] py-12">
        <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-4)] m-0 mb-6 tracking-[-.3px] text-center">
          Customer reviews
        </h2>
        <div className="grid grid-cols-1 lg:grid-cols-3 gap-5 mt-8">
          {TESTIMONIALS.map((t) => (
            <div key={t.name} className="border-t border-[var(--divider)] pt-5">
              <Stars />
              <p className="text-[var(--text-md)] text-[var(--neutral-4)] leading-[1.8] m-0 mb-6">
                {t.text}
              </p>
              <div className="flex items-center gap-3">
                <img src={t.avatar} alt={t.name} className="w-[42px] h-[42px] rounded-full object-cover" />
                <div>
                  <div className="text-[var(--text-sm)] font-bold text-[var(--neutral-4)]">{t.name}</div>
                  <div className="text-[var(--text-xs)] text-[var(--neutral-3)]">{t.role}</div>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* ── 15. NEWSLETTER ── */}
      <section
        id="newsletter"
        className="relative overflow-hidden bg-[var(--hero-bg)] rounded-bl-[var(--r-xl)] py-16 px-[var(--gutter)] text-center"
      >
        <div className="pointer-events-none absolute inset-0 bg-[linear-gradient(221deg,rgba(23,23,23,0)_28%,rgba(23,23,23,.6)_91%)]" />
        <div className="relative z-[1] max-w-[var(--max-w)] mx-auto">
          <h2 className="text-[var(--text-2xl)] font-semibold text-[var(--neutral-1)] m-0 mb-2">
            Join our mailing list
          </h2>
          <p className="text-[var(--text-sm)] text-[var(--neutral-1)] m-0 mb-6">
            Subscribe today and Get 10% off your first purchase
          </p>
          {subscribed ? (
            <p className="text-white font-bold">You're subscribed!</p>
          ) : (
            <form
              className="flex items-center max-w-[570px] mx-auto mb-6 bg-[rgba(255,255,255,.10)] border border-white rounded-[var(--r-pill)] backdrop-blur-[5px] overflow-hidden h-[45px] px-[6px] pl-5"
              onSubmit={handleSubscribe}
            >
              <input
                className="flex-1 bg-transparent border-none outline-none text-[var(--text-sm)] text-white font-[var(--font)]"
                type="email"
                placeholder="Email address"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                required
              />
              <button className="bg-transparent border-none text-white font-bold text-[var(--text-sm)] px-3" type="submit">
                Subscribe
              </button>
            </form>
          )}
          <div className="flex gap-3 justify-center">
            <img src={ASSETS.facebook} alt="Facebook" className="w-[22px] h-[22px] brightness-[10]" />
            <img src={ASSETS.twitter} alt="Twitter" className="w-[22px] h-[22px] brightness-[10]" />
            <img src={ASSETS.instagram} alt="Instagram" className="w-[22px] h-[22px] brightness-[10]" />
          </div>
        </div>
      </section>

      {/* ── 16. FOOTER ── */}
      <footer className="bg-[var(--footer-bg)] px-[var(--gutter)] pt-[42px] pb-6">
        <div className="max-w-[var(--max-w)] mx-auto">
          <div className="grid grid-cols-1 lg:grid-cols-[200px_1fr] gap-8 lg:gap-20 pb-6">
            <div className="flex flex-col gap-1">
              <img src={ASSETS.muradText} alt="Murad" className="h-[13px] object-contain" />
              <hr className="h-[2px] bg-[var(--footer-accent)] border-0 m-0" />
              <img src={ASSETS.furnihome} alt="Furnihome" className="h-[13px] object-contain" />
              <hr className="h-[2px] bg-[var(--footer-accent)] border-0 m-0" />
              <div className="flex gap-[10px] mt-4">
                <img src={ASSETS.facebook} alt="Facebook" className="w-3 h-3" />
                <img src={ASSETS.twitter} alt="Twitter" className="w-3 h-3" />
                <img src={ASSETS.instagram} alt="Instagram" className="w-3 h-3" />
              </div>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-10">
              {Object.entries(FOOTER_LINKS).map(([title, links]) => (
                <div key={title}>
                  <h3 className="text-[var(--text-sm)] font-bold text-[var(--neutral-4)] uppercase tracking-[.24px] m-0 mb-3">
                    {title}
                  </h3>
                  <ul className="list-none m-0 p-0">
                    {links.map((link) => (
                      <li key={link} className="mb-0">
                        <a href="#" className="text-[var(--text-sm)] font-medium text-[var(--neutral-2)] leading-[2.6] hover:text-[var(--brand)]">
                          {link}
                        </a>
                      </li>
                    ))}
                  </ul>
                </div>
              ))}
            </div>
          </div>

          <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between border-t border-[var(--divider)] pt-4 mt-4 gap-4">
            <span className="text-[var(--text-xs)] text-[var(--neutral-2)]">
              © Copyright, Murad 2025. Designed by LA
            </span>
            <div className="flex gap-2">
              {PAYMENT_ICONS.map(({ src, alt }) => (
                <img key={alt} src={src} alt={alt} className="h-7 w-7 object-contain" />
              ))}
            </div>
          </div>
        </div>
      </footer>

    </div>
  );
}
