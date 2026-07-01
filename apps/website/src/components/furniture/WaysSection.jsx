import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

const WAYS_CARDS = [
  {
    key: "living",
    variant: "work",
    tag: "Living spaces",
    eyebrow: "Room design",
    title: "Plan a living room that feels finished",
    desc: "Browse sofa layouts, coffee tables, lighting, storage, and soft furnishing ideas before requesting an estimate.",
    link: "Explore living room ideas",
    href: "/inspiration-gallery?category=space_designer&subcategory=living_room",
    image: "/subcategories/living-room.jpg",
    alt: "Modern living room design inspiration with sofa, coffee table, and warm natural light",
    note: "Live inspiration",
    stat: "Estimate-ready ideas",
    metrics: ["Sofas", "Tables", "Lighting"],
  },
  {
    key: "bedroom",
    variant: "rooms",
    tag: "Bedroom refresh",
    eyebrow: "Bedroom design",
    title: "Shape a calmer bedroom with confidence",
    desc: "Compare wardrobes, bed frames, bedside storage, wall finishes, and warm layered textures in one place.",
    link: "Explore bedroom ideas",
    href: "/inspiration-gallery?category=space_designer&subcategory=bedroom",
    image: "/subcategories/bedroom.jpg",
    alt: "Cozy bedroom design inspiration with upholstered bed, wardrobes, and warm lighting",
    note: "Styled references",
    stat: "Wardrobe-ready",
    metrics: ["Beds", "Wardrobes", "Side tables"],
  },
];

function WaysVisual({ card }) {
  return (
    <div className="est-ways-card__visual-inner">
      <img
        className="est-ways-card__image"
        src={card.image}
        alt={card.alt}
        loading="lazy"
        draggable="false"
      />
      <div className="est-ways-card__shade" aria-hidden="true" />
      <div className="est-ways-card__badge est-ways-card__badge--top">{card.note}</div>
      <div className="est-ways-card__badge est-ways-card__badge--bottom">{card.stat}</div>
      <div className="est-ways-card__metrics" aria-label={`${card.title} focus areas`}>
        {card.metrics.map((metric) => (
          <span key={metric}>{metric}</span>
        ))}
      </div>
    </div>
  );
}

export function WaysSection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress({
    endLineRatio: 0.5,
    easing: 0.52,
  });
  const motionStyle = {
    transform: `translateX(${(1 - progress) * 28}${slideUnit}) translateY(${(1 - progress) * 4}px) scale(${0.988 + progress * 0.012})`,
    opacity: 0.72 + progress * 0.28,
    filter: `blur(${(1 - progress) * 1.2}px)`,
  };

  return (
    <section ref={outerRef} className="est-ways" id="ways" aria-labelledby="est-ways-title">
      <div className="est-ways__motion" style={motionStyle}>
        <div className="est-ways__head">
          <p className="est-ways__kicker">Everything for your home</p>
          <h2 id="est-ways-title" className="est-ways__title">
            Design ideas that move straight into estimates
          </h2>
          <p className="est-ways__sub">
            Explore room-specific inspiration, compare materials and layouts, then open the matching gallery collection when you are ready to plan.
          </p>
        </div>

        <div className="est-ways__cards">
          {WAYS_CARDS.map((card) => (
            <article
              key={card.key}
              className={`est-ways-card est-ways-card--${card.variant}`}
            >
              <div className="est-ways-card__visual">
                <WaysVisual card={card} />
              </div>

              <div className="est-ways-card__body">
                <span className="est-ways-card__eyebrow">{card.eyebrow}</span>
                <p className="est-ways-card__tag">{card.tag}</p>
                <h3 className="est-ways-card__title">{card.title}</h3>
                <p className="est-ways-card__desc">{card.desc}</p>
                <a href={card.href} className="est-ways-card__link">
                  {card.link} <span aria-hidden="true">-&gt;</span>
                </a>
              </div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
