const FEATURE_ROWS = [
  {
    id: "browse",
    flip: false,
    tag: "Smart shopping",
    title: "Browse by room, style, or budget",
    body: "Filter through curated collections using room size, material, and visual style so the shortlist already feels aligned with your home.",
    link: "Start browsing",
    image: "browse",
    chips: [
      { pos: "tl", icon: "📐", label: "Room match", value: "12 × 15 ft living room" },
      { pos: "br", icon: "✨", label: "Best fit", value: "Modern warm minimal" },
    ],
  },
  {
    id: "estimate",
    flip: true,
    tag: "Instant pricing",
    title: "Get accurate estimates before you buy",
    body: "See item totals, delivery, installation, and setup in one place, then share the estimate with family or contractors in a single click.",
    link: "Calculate estimate",
    image: "estimate",
    chips: [
      { pos: "tl", icon: "📊", label: "Total cost", value: "$2,340 all-inclusive" },
      { pos: "br", icon: "👥", label: "Shared with", value: "3 collaborators" },
    ],
  },
  {
    id: "design",
    flip: false,
    tag: "Expert consultation",
    title: "Work with professional designers",
    body: "Book a free video call with our interior team for layout advice, styling suggestions, and practical guidance that turns options into a real plan.",
    link: "Schedule consultation",
    image: "design",
    chips: [
      { pos: "tl", icon: "📅", label: "Next available", value: "Today, 2:00 PM" },
      { pos: "br", icon: "⭐", label: "Designer rating", value: "4.9 / 5 stars" },
    ],
  },
  {
    id: "delivery",
    flip: true,
    tag: "White-glove service",
    title: "Delivered, assembled, and placed perfectly",
    body: "Our crew handles placement, assembly, and cleanup so your space arrives finished, not half done with cardboard still on the floor.",
    link: "Book delivery",
    image: "delivery",
    chips: [
      { pos: "tl", icon: "📦", label: "Delivery window", value: "Tomorrow, 9-12 AM" },
      { pos: "br", icon: "🔧", label: "Assembly", value: "Included in service" },
    ],
  },
];

export function FeatureRowsSection() {
  return (
    <section className="est-feats" id="features" aria-labelledby="est-feats-title">
      <div className="est-feats__inner">
        {FEATURE_ROWS.map((feature, index) => (
          <article
            key={feature.id}
            className={`est-feat${feature.flip ? " est-feat--flip" : ""}`}
          >
            <div className="est-feat__copy">
              <p className="est-feat__tag">{feature.tag}</p>
              <h3
                id={index === 0 ? "est-feats-title" : undefined}
                className="est-feat__title"
              >
                {feature.title}
              </h3>
              <p className="est-feat__body">{feature.body}</p>
              <a href="#popular" className="est-feat__link">
                {feature.link} <span aria-hidden="true">→</span>
              </a>
            </div>

            <div className={`est-feat__visual est-feat__visual--${feature.image}`} aria-hidden="true">
              <div className="est-feat__media" />
              {feature.chips.map((chip) => (
                <div key={`${feature.id}-${chip.pos}`} className={`est-feat__chip est-feat__chip--${chip.pos}`}>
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
