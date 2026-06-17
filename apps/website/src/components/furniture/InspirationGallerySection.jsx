import { INSPIRATION_GALLERY } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

export function InspirationGallerySection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress();
  const tx = (1 - progress) * 120;
  const motionStyle = {
    transform: `translateX(${tx}${slideUnit}) translateY(${(1 - progress) * 20}px) scale(${0.94 + progress * 0.06}) rotate(${(1 - progress) * 0.8}deg)`,
    opacity: 0.2 + progress * 0.8,
    filter: `blur(${(1 - progress) * 6}px)`,
  };

  return (
    <div ref={outerRef} className="est-inspiration-outer">
      <section
        className="est-inspiration"
        id="inspiration"
        aria-labelledby="est-inspiration-title"
        style={motionStyle}
      >
        <div className="est-inspiration__head">
          <div>
            <p className="est-ways__kicker">Inspiration gallery</p>
            <h2 id="est-inspiration-title" className="est-inspiration__title">
              See how the app turns ideas into finished rooms
            </h2>
          </div>
          <p className="est-inspiration__sub">
            Browse room-first inspiration, save the looks you love, and move straight from
            moodboard to estimate.
          </p>
        </div>

        <div className="est-inspiration__grid">
          {INSPIRATION_GALLERY.map((item, index) => (
            <article
              key={item.id}
              className={`est-inspiration-card est-inspiration-card--${index === 0 ? "hero" : "tile"}`}
            >
              <div
                className="est-inspiration-card__media"
                aria-hidden="true"
                style={{
                  backgroundImage: `linear-gradient(180deg, rgba(17,17,16,.06) 0%, rgba(17,17,16,.55) 100%), url(${item.image})`,
                }}
              />
              <div className="est-inspiration-card__content">
                <div className="est-inspiration-card__topline">
                  <span className="est-inspiration-card__tag">{item.tag}</span>
                  <span className="est-inspiration-card__meta">{item.meta}</span>
                </div>
                <h3 className="est-inspiration-card__title">{item.title}</h3>
                <p className="est-inspiration-card__body">{item.body}</p>
                <a href="#contact" className="est-inspiration-card__link">
                  Get this look <span aria-hidden="true">→</span>
                </a>
              </div>
            </article>
          ))}
        </div>
      </section>
    </div>
  );
}
