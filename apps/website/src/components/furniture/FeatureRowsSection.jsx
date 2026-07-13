import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";


const FEATURE_ROWS = [
  {
    id: "browse",
    step: "01",
    title: "Choose the design direction before work begins",
    body: "Start with the inspiration gallery, compare rooms and product styles, then select the look, finish, and category that best fits the project.",
    image: "browse",
    imageSrc: "public\feature-steps\step 01.png",
    imageAlt: "Luxury design boards and multiple premium room concepts shown for design selection",
    accent: "#2d6a4f",
    accentLight: "rgba(45,106,79,0.10)",
  },
  {
    id: "estimate",
    step: "02",
    title: "Collect accurate measurements from the user",
    body: "After the design is selected, collect room size, opening dimensions, wall lengths, placement notes, and site photos so the estimate starts from real project details.",
    image: "estimate",
    imageSrc: "public\feature-steps\step 02.png",
    imageAlt: "Luxury kitchen consultation scene showing accurate measurement collection on site",
    accent: "#1a5c7a",
    accentLight: "rgba(26,92,122,0.10)",
  },
  {
    id: "design",
    step: "03",
    title: "Build a complete estimate from the selected design",
    body: "Use the chosen design and measurements to calculate materials, fabrication, installation, delivery, and finishing details before the project is approved.",
    image: "design",
    imageSrc: "public\feature-steps\step 03.png",
    imageAlt: "Luxury bedroom planning scene with samples and drawings used for complete project estimation",
    accent: "#7a4a1a",
    accentLight: "rgba(122,74,26,0.10)",
  },
  {
    id: "delivery",
    step: "04",
    title: "Deliver the full project with installation in mind",
    body: "Move from approved estimate to fabrication, delivery, installation, and final finishing so the selected design becomes a completed project.",
    image: "delivery",
    imageSrc: "public\feature-steps\step 04.png",
    imageAlt: "Completed luxury villa entrance and custom gate representing full project delivery",
    accent: "#4a2d6a",
    accentLight: "rgba(74,45,106,0.10)",
  },
];

function FeatureCard({ feature, index }) {
  const [cardRef, progress] = useScrollRevealProgress({
    endLineRatio: 0.55,
    easing: 0.12,
  });

  const isVisible = progress > 0.1;
  const settle = 1 - progress;
  const dir = index % 2 === 0 ? 1 : -1;

  const cardStyle = {
    opacity: Math.min(1, 0.3 + progress * 0.7),
    transform: `translateY(${settle * 60}px) scale(${0.96 + progress * 0.04})`,
    filter: `blur(${settle * 2}px)`,
  };

  const imageStyle = {
    opacity: Math.min(1, 0.2 + progress * 0.8),
    transform: `translateX(${dir * -1 * settle * 48}px) scale(${0.92 + progress * 0.08})`,
    filter: `blur(${settle * 1.2}px) saturate(${0.7 + progress * 0.3})`,
  };

  const copyStyle = {
    opacity: Math.min(1, 0.15 + progress * 0.85),
    transform: `translateX(${dir * settle * 36}px) translateY(${settle * 14}px)`,
    filter: `blur(${settle * 0.8}px)`,
  };

  return (
    <article
      ref={cardRef}
      data-step={feature.step}
      className={`sf-card${isVisible ? " sf-card--visible" : ""}`}
      style={{ ...cardStyle, "--accent": feature.accent, "--accent-light": feature.accentLight }}
      aria-label={`Step ${feature.step}: ${feature.title}`}
    >
      <div className="sf-card__icon" aria-hidden="true">
        <WhatsAppIcon />
      </div>

      <div
        className={`sf-card__media sf-card__media--${feature.image}`}
        style={imageStyle}
      >
        <img
          className="sf-card__img"
          src={feature.imageSrc}
          alt={feature.imageAlt}
          loading="lazy"
          draggable="false"
        />
        <div className="sf-card__shimmer" aria-hidden="true" />
        <div className="sf-card__watermark" aria-hidden="true">{feature.step}</div>
      </div>

      <div className="sf-card__copy" style={copyStyle}>
        <h3
          id={index === 0 ? "est-feats-title" : undefined}
          className="sf-card__title"
        >
          {feature.title}
        </h3>
        <p className="sf-card__body">{feature.body}</p>

        <div className="sf-card__progress" aria-hidden="true">
          <div
            className="sf-card__progress-fill"
            style={{ transform: `scaleX(${Math.max(0.06, progress)})` }}
          />
        </div>
      </div>

      <div className="sf-card__glow sf-card__glow--a" aria-hidden="true" />
      <div className="sf-card__glow sf-card__glow--b" aria-hidden="true" />
    </article>
  );
}

export function FeatureRowsSection() {
  return (
    <section
      className="sf-section"
      id="features"
      aria-labelledby="est-feats-title"
    >
      <header className="sf-section__header">
        <p className="sf-section__eyebrow">How it works</p>
        <h2 className="sf-section__heading">Four steps to a complete project</h2>
        <p className="sf-section__sub">
          From inspiration to installation - every step is tracked, measured, and priced.
        </p>
      </header>

      <div className="sf-cards">
        {FEATURE_ROWS.map((feature, index) => (
          <FeatureCard key={feature.id} feature={feature} index={index} />
        ))}
      </div>
    </section>
  );
}
