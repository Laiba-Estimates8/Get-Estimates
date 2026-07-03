import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

const FEATURE_ROWS = [
  {
    id: "browse",
    flip: false,
    tag: "Step 01 - Design selection",
    title: "Choose the design direction before work begins",
    body: "Start with the inspiration gallery, compare rooms and product styles, then select the look, finish, and category that best fits the project.",
    link: "Select a design",
    href: "/inspiration-gallery",
    image: "browse",
    imageSrc: "/feature-steps/design-selection-luxury.png",
    imageAlt: "Luxury design boards and multiple premium room concepts shown for design selection",
    chips: [
      { pos: "tl", icon: "01", label: "Select", value: "Design + finish" },
      { pos: "br", icon: "+", label: "Shortlist", value: "Save clear ideas" },
    ],
  },
  {
    id: "estimate",
    flip: true,
    tag: "Step 02 - Measurements",
    title: "Collect accurate measurements from the user",
    body: "After the design is selected, collect room size, opening dimensions, wall lengths, placement notes, and site photos so the estimate starts from real project details.",
    link: "Prepare measurements",
    href: "/inspiration-gallery?category=space_designer&subcategory=kitchen",
    image: "estimate",
    imageSrc: "/feature-steps/measurements-luxury.png",
    imageAlt: "Luxury kitchen consultation scene showing accurate measurement collection on site",
    chips: [
      { pos: "tl", icon: "02", label: "Measure", value: "Sizes + photos" },
      { pos: "br", icon: "OK", label: "Confirm", value: "Site requirements" },
    ],
  },
  {
    id: "design",
    flip: false,
    tag: "Step 03 - Complete estimation",
    title: "Build a complete estimate from the selected design",
    body: "Use the chosen design and measurements to calculate materials, fabrication, installation, delivery, and finishing details before the project is approved.",
    link: "Review estimate details",
    href: "/inspiration-gallery?category=space_designer&subcategory=bedroom",
    image: "design",
    imageSrc: "/feature-steps/complete-estimate-luxury.png",
    imageAlt: "Luxury bedroom planning scene with samples and drawings used for complete project estimation",
    chips: [
      { pos: "tl", icon: "03", label: "Estimate", value: "Material + labor" },
      { pos: "br", icon: "$", label: "Budget", value: "Clear project cost" },
    ],
  },
  {
    id: "delivery",
    flip: true,
    tag: "Step 04 - Complete project",
    title: "Deliver the full project with installation in mind",
    body: "Move from approved estimate to fabrication, delivery, installation, and final finishing so the selected design becomes a completed project.",
    link: "Plan project delivery",
    href: "/inspiration-gallery?category=doors_gate&subcategory=main_gate",
    image: "delivery",
    imageSrc: "/feature-steps/project-delivery-luxury.png",
    imageAlt: "Completed luxury villa entrance and custom gate representing full project delivery",
    chips: [
      { pos: "tl", icon: "04", label: "Deliver", value: "Fabricate + install" },
      { pos: "br", icon: "#", label: "Finish", value: "Complete handover" },
    ],
  },
];

function FeatureRow({ feature, index }) {
  const [rowRef, progress] = useScrollRevealProgress({
    endLineRatio: 0.62,
    easing: 0.16,
  });
  const direction = feature.flip ? -1 : 1;
  const isVisible = progress > 0.14;
  const settle = 1 - progress;

  const rowStyle = {
    opacity: 0.46 + progress * 0.54,
    transform: `translate3d(0, ${settle * 54}px, 0) scale(${0.968 + progress * 0.032})`,
    filter: `blur(${settle * 1.5}px)`,
  };

  const copyStyle = {
    opacity: 0.28 + progress * 0.72,
    transform: `translate3d(${direction * settle * 32}px, ${settle * 20}px, 0)`,
    filter: `blur(${settle * 1.1}px)`,
  };

  const visualStyle = {
    opacity: 0.4 + progress * 0.6,
    transform: `translate3d(${direction * -1 * settle * 44}px, ${settle * 10}px, 0) scale(${0.95 + progress * 0.05}) rotateX(${settle * 4}deg) rotateY(${direction * settle * 7}deg)`,
    filter: `blur(${settle * 0.8}px) saturate(${0.88 + progress * 0.12})`,
  };

  return (
    <article
      ref={rowRef}
      data-reveal-row={index}
      className={`est-feat${feature.flip ? " est-feat--flip" : ""}${isVisible ? " is-visible" : ""}`}
      style={rowStyle}
    >
      <div className="est-feat__copy" style={copyStyle}>
        <p className="est-feat__tag">{feature.tag}</p>
        <h3 id={index === 0 ? "est-feats-title" : undefined} className="est-feat__title">
          {feature.title}
        </h3>
        <p className="est-feat__body">{feature.body}</p>
        <a href={feature.href} className="est-feat__link">
          {feature.link} <span aria-hidden="true">-&gt;</span>
        </a>
      </div>

      <div className={`est-feat__visual est-feat__visual--${feature.image}`} style={visualStyle}>
        <img
          className="est-feat__image"
          src={feature.imageSrc}
          alt={feature.imageAlt}
          loading="lazy"
          draggable="false"
        />
        <div className="est-feat__media" aria-hidden="true" />
        {feature.chips.map((chip, chipIndex) => {
          const chipSettle = Math.max(0, settle - chipIndex * 0.08);
          const chipDirection = chip.pos === "tl" ? -1 : 1;
          return (
            <div
              key={`${feature.id}-${chip.pos}`}
              className={`est-feat__chip est-feat__chip--${chip.pos}`}
              style={{
                opacity: Math.min(1, 0.2 + progress * 1.15),
                transform: `translate3d(${chipDirection * chipSettle * 20}px, ${chipSettle * 18}px, 0) scale(${0.9 + progress * 0.1})`,
              }}
            >
              <div className="est-feat__chip-icon">{chip.icon}</div>
              <div className="est-feat__chip-info">
                <span className="est-feat__chip-label">{chip.label}</span>
                <span>{chip.value}</span>
              </div>
            </div>
          );
        })}
      </div>
    </article>
  );
}

export function FeatureRowsSection() {
  return (
    <section className="est-feats est-feats--rows" id="features" aria-labelledby="est-feats-title">
      <div className="est-feats__inner">
        {FEATURE_ROWS.map((feature, index) => <FeatureRow key={feature.id} feature={feature} index={index} />)}
      </div>
    </section>
  );
}
