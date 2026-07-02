import { useEffect, useRef, useState } from "react";

const FEATURE_ROWS = [
  {
    id: "browse",
    flip: false,
    tag: "Inspiration discovery",
    title: "Browse real room ideas by space and finish",
    body: "Explore living rooms, bedrooms, kitchens, wardrobes, doors, railings, marble, and ceiling ideas with filters that move you from inspiration to a focused shortlist.",
    link: "Open inspiration gallery",
    href: "/inspiration-gallery",
    image: "browse",
    imageSrc: "/subcategories/living-room.jpg",
    imageAlt: "Warm living room inspiration with modern furniture and natural light",
    chips: [
      { pos: "tl", icon: "/", label: "Filter", value: "Room, style, budget" },
      { pos: "br", icon: "+", label: "Collections", value: "Live gallery ideas" },
    ],
  },
  {
    id: "estimate",
    flip: true,
    tag: "Estimate planning",
    title: "Compare project costs before you commit",
    body: "Shortlist the look you want, then request clearer material, delivery, installation, and setup guidance before making a purchase decision.",
    link: "View kitchen estimates",
    href: "/inspiration-gallery?category=space_designer&subcategory=kitchen",
    image: "estimate",
    imageSrc: "/subcategories/kitchen.jpg",
    imageAlt: "Modern kitchen design inspiration for estimating cabinetry and finishes",
    chips: [
      { pos: "tl", icon: "$", label: "Plan", value: "Materials + install" },
      { pos: "br", icon: "OK", label: "Before buying", value: "Compare options" },
    ],
  },
  {
    id: "design",
    flip: false,
    tag: "Design support",
    title: "Turn bedroom inspiration into a styled plan",
    body: "Use bedroom, wardrobe, lighting, and panel references to describe the finish you want, then share a clearer brief with our support team.",
    link: "Explore bedroom design",
    href: "/inspiration-gallery?category=space_designer&subcategory=bedroom",
    image: "design",
    imageSrc: "/subcategories/bedroom.jpg",
    imageAlt: "Calm bedroom design inspiration with wardrobes and warm wall finishes",
    chips: [
      { pos: "tl", icon: "*", label: "Style brief", value: "Bedroom + wardrobe" },
      { pos: "br", icon: "->", label: "Support", value: "Share clearer ideas" },
    ],
  },
  {
    id: "delivery",
    flip: true,
    tag: "Installed finish",
    title: "Plan doors, gates, and fixtures with install in mind",
    body: "Review entry, gate, railing, and room-door references so your estimate conversation includes size, placement, finish, and installation needs.",
    link: "Browse main gate ideas",
    href: "/inspiration-gallery?category=doors_gate&subcategory=main_gate",
    image: "delivery",
    imageSrc: "/subcategories/main-gate.jpg",
    imageAlt: "Modern main gate and entrance inspiration for installation planning",
    chips: [
      { pos: "tl", icon: "[]", label: "Fit", value: "Entry + gate sizing" },
      { pos: "br", icon: "#", label: "Install", value: "Finish-aware planning" },
    ],
  },
];

export function FeatureRowsSection() {
  const sectionRef = useRef(null);
  const [visibleRows, setVisibleRows] = useState([]);

  useEffect(() => {
    const root = sectionRef.current;
    if (!root) return undefined;

    const cards = Array.from(root.querySelectorAll("[data-reveal-row]"));

    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (!entry.isIntersecting) return;
          const index = Number(entry.target.getAttribute("data-reveal-row"));
          setVisibleRows((current) => (current.includes(index) ? current : [...current, index]));
          observer.unobserve(entry.target);
        });
      },
      { threshold: 0.2, rootMargin: "0px 0px -10% 0px" }
    );

    cards.forEach((card) => observer.observe(card));

    return () => observer.disconnect();
  }, []);

  return (
    <section ref={sectionRef} className="est-feats est-feats--rows" id="features" aria-labelledby="est-feats-title">
      <div className="est-feats__inner">
        {FEATURE_ROWS.map((feature, index) => (
          <article
            key={feature.id}
            data-reveal-row={index}
            className={`est-feat${feature.flip ? " est-feat--flip" : ""}${visibleRows.includes(index) ? " is-visible" : ""}`}
          >
            <div className="est-feat__copy" style={{ transitionDelay: `${index * 90}ms` }}>
              <p className="est-feat__tag">{feature.tag}</p>
              <h3 id={index === 0 ? "est-feats-title" : undefined} className="est-feat__title">
                {feature.title}
              </h3>
              <p className="est-feat__body">{feature.body}</p>
              <a href={feature.href} className="est-feat__link">
                {feature.link} <span aria-hidden="true">-&gt;</span>
              </a>
            </div>

            <div
              className={`est-feat__visual est-feat__visual--${feature.image}`}
              style={{ transitionDelay: `${index * 120 + 100}ms` }}
            >
              <img
                className="est-feat__image"
                src={feature.imageSrc}
                alt={feature.imageAlt}
                loading="lazy"
                draggable="false"
              />
              <div className="est-feat__media" aria-hidden="true" />
              {feature.chips.map((chip) => (
                <div
                  key={`${feature.id}-${chip.pos}`}
                  className={`est-feat__chip est-feat__chip--${chip.pos}`}
                  style={{ transitionDelay: `${index * 120 + 180}ms` }}
                >
                  <div className="est-feat__chip-icon">{chip.icon}</div>
                  <div className="est-feat__chip-info">
                    <span className="est-feat__chip-label">{chip.label}</span>
                    <span>{chip.value}</span>
                  </div>
                </div>
              ))}
            </div>
          </article>
        ))}
      </div>
    </section>
  );
}
