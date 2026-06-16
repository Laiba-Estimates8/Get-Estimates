import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

const WAYS_CARDS = [
  {
    key: "living",
    variant: "work",
    tag: "Living spaces",
    title: "Curate your living room from scratch",
    desc: "Upload room photos, set your budget, and get tailored furniture suggestions that feel cohesive from sofa to lighting.",
    link: "Explore living room",
    rows: ["med", "long", "short", "med"],
    note: "3 layouts matched",
    stat: "From $1,240",
  },
  {
    key: "bedroom",
    variant: "rooms",
    tag: "Bedroom refresh",
    title: "Build a calmer, better styled retreat",
    desc: "Compare bed frames, wardrobes, side tables, and soft furnishings in one elegant flow before you commit.",
    link: "Shop bedroom",
    rows: ["short", "long", "med", "short"],
    note: "Free designer review",
    stat: "2 day estimate",
  },
];

function WaysMock({ card }) {
  return (
    <div className="est-ways-card__mock" aria-hidden="true">
      <div className="est-ways-card__mock-bar">
        <div className="est-ways-card__mock-dot" />
        <div className="est-ways-card__mock-dot" />
        <div className="est-ways-card__mock-dot" />
      </div>
      <div className="est-ways-card__mock-body">
        {card.rows.map((row, i) => (
          <div
            key={`${card.key}-${row}-${i}`}
            className={`est-ways-card__mock-line est-ways-card__mock-line--${row}${i === 2 ? " est-ways-card__mock-line--brand" : ""}`}
          />
        ))}
        <div className={`est-ways-card__mock-thumb est-ways-card__mock-thumb--${card.key}`} />
      </div>
      <div className="est-ways-card__badge est-ways-card__badge--top">{card.note}</div>
      <div className="est-ways-card__badge est-ways-card__badge--bottom">{card.stat}</div>
    </div>
  );
}

export function WaysSection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress({
    endLineRatio: 0.36,
    easing: 0.34,
  });
  const motionStyle = {
    transform: `translateX(${(1 - progress) * 56}${slideUnit}) translateY(${(1 - progress) * 10}px) scale(${0.975 + progress * 0.025})`,
    opacity: 0.34 + progress * 0.66,
    filter: `blur(${(1 - progress) * 4}px)`,
  };

  return (
    <section ref={outerRef} className="est-ways" id="ways" aria-labelledby="est-ways-title">
      <div className="est-ways__motion" style={motionStyle}>
        <div className="est-ways__head">
        <p className="est-ways__kicker">Everything for your home</p>
        <h2 id="est-ways-title" className="est-ways__title">
          Ways to use Get Estimates
        </h2>
        <p className="est-ways__sub">
          From browsing inspiration to booking delivery, we cover every step of
          making your home feel more considered.
        </p>
        </div>

        <div className="est-ways__cards">
          {WAYS_CARDS.map((card) => (
            <article
              key={card.key}
              className={`est-ways-card est-ways-card--${card.variant}`}
            >
              <div className="est-ways-card__visual">
                <WaysMock card={card} />
              </div>

              <div className="est-ways-card__body">
                <p className="est-ways-card__tag">{card.tag}</p>
                <h3 className="est-ways-card__title">{card.title}</h3>
                <p className="est-ways-card__desc">{card.desc}</p>
                <a href="#popular" className="est-ways-card__link">
                  {card.link} <span aria-hidden="true">→</span>
                </a>
              </div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
