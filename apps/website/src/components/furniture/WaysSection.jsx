import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

const ABOUT_CARDS = [
  {
    key: "what-we-do",
    eyebrow: "What we do",
    title: "We make home project planning easier",
    desc: "Get Estimates helps homeowners explore design ideas, compare project categories, and move from inspiration to a clearer estimate request without guessing where to start.",
    points: ["Home improvement ideas", "Category-based browsing", "Estimate-ready planning"],
  },
  {
    key: "how-we-help",
    eyebrow: "How we help",
    title: "We connect ideas with practical next steps",
    desc: "From doors, gates, railings, ceilings, cabinets, rooms, and marble finishes, the website organizes inspiration so homeowners can shortlist what they like before asking for pricing.",
    points: ["Shortlist favorite designs", "Compare materials and styles", "Prepare better project details"],
  },
  {
    key: "why-it-matters",
    eyebrow: "Why it matters",
    title: "Clearer details create better estimates",
    desc: "When project choices are easier to explain, homeowners and service teams can have a more focused conversation about scope, measurements, budget, and delivery expectations.",
    points: ["Less confusion", "Better conversations", "More confident decisions"],
  },
];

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
          <p className="est-ways__kicker">About Get Estimates</p>
          <h2 id="est-ways-title" className="est-ways__title">
            We help homeowners turn ideas into clear project requests
          </h2>
          <p className="est-ways__sub">
            Get Estimates is built for people planning home upgrades. We bring design inspiration, category discovery, and estimate preparation into one simple experience so every project can start with better clarity.
          </p>
        </div>

        <div className="est-ways__cards est-ways__cards--about">
          {ABOUT_CARDS.map((card) => (
            <article
              key={card.key}
              className="est-ways-card est-ways-card--about"
            >
              <div className="est-ways-card__body">
                <span className="est-ways-card__eyebrow">{card.eyebrow}</span>
                <h3 className="est-ways-card__title">{card.title}</h3>
                <p className="est-ways-card__desc">{card.desc}</p>
                <ul className="est-ways-card__list" aria-label={`${card.title} details`}>
                  {card.points.map((point) => (
                    <li key={point}>{point}</li>
                  ))}
                </ul>
              </div>
            </article>
          ))}
        </div>
      </div>
    </section>
  );
}
