import { POPULAR_CATEGORIES } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

const CATEGORY_IMAGES = [
  { src: "/cat-living-room.png", label: "Living room furniture" },
  { src: "/cat-bedroom.png", label: "Bedroom furniture" },
  { src: "/cat-dining-room.png", label: "Dining room furniture" },
  { src: "/cat-office.png", label: "Office furniture" },
  { src: "/cat-outdoor.png", label: "Outdoor furniture" },
  { src: "/cat-entryway.png", label: "Entryway furniture" },
  { src: "/cat-vintage.png", label: "Vintage furniture" },
  { src: "/cat-home-decor.png", label: "Home decor" },
  { src: "/cat-accessories.png", label: "Accessories" },
  { src: "/cat-kids.png", label: "Kids furniture" },
  { src: "/cat-accent.png", label: "Accent furniture" },
  { src: "/cat-misc.png", label: "Miscellaneous" },
];

const CATEGORY_ROUTE_MAP = {
  "Living Room Furniture": "living-room-furniture",
  "Bedroom Furniture": "bedroom-furniture",
  "Dining Room Furniture": "dining-room-furniture",
  "Office Furniture": "office-furniture",
  "Outdoor Furniture": "outdoor-furniture",
  "Entryway Furniture": "entryway-furniture",
  "Vintage Furniture": "vintage-furniture",
  "Home Décor": "home-decor",
  "Accessories": "accessories",
  "Kids’ Furniture": "kids-furniture",
  "Accent Furniture": "accent-furniture",
  "Miscellaneous": "miscellaneous",
};

/** Slide in from the left viewport edge (use vw so offset is not limited by element width). */
export function PopularSection() {
  const [outerRef, progress, slideUnit] = useScrollRevealProgress({
    endLineRatio: 0.4,
    easing: 0.34,
  });
  const tx = -(1 - progress) * 72;
  const motionStyle = {
    transform: `translateX(${tx}${slideUnit}) translateY(${(1 - progress) * 12}px) scale(${0.96 + progress * 0.04}) rotate(${-(1 - progress) * 0.45}deg)`,
    opacity: 0.34 + progress * 0.66,
    filter: `blur(${(1 - progress) * 3.5}px)`,
  };

  const getCategoryHref = (name) =>
    `/inspiration-gallery?category=${CATEGORY_ROUTE_MAP[name] ?? "living-room-furniture"}`;

  return (
    <div ref={outerRef} className="est-cats-outer">
      <section className="est-cats" id="popular" aria-labelledby="est-furn-popular-title">
        <div className="est-cats__inner" style={motionStyle}>
          <div className="est-cats__head">
            <div>
              <p className="est-ways__kicker">Curated collections</p>
              <h2 id="est-furn-popular-title" className="est-cats__title">
                Popular Categories
              </h2>
            </div>
            <a
              href="/inspiration-gallery"
              className="est-cats__all"
            >
              View all collections <span aria-hidden="true">→</span>
            </a>
          </div>
          <div className="est-cats__grid">
            {POPULAR_CATEGORIES.map((c, index) => {
              const image = CATEGORY_IMAGES[index % CATEGORY_IMAGES.length];

              return (
                <a
                  key={c.name}
                  href={getCategoryHref(c.name)}
                  className="est-cat"
                >
                  <div className="est-cat__media" aria-hidden="true">
                    <div
                      className="est-cat__photo"
                      style={{
                        backgroundImage: `linear-gradient(180deg, rgba(15,18,16,.08) 0%, rgba(15,18,16,.34) 100%), url(${image.src})`,
                      }}
                    />
                  </div>
                  <span className="est-cat__name">{c.name}</span>
                  <span className="est-cat__count">{c.count}</span>
                </a>
              );
            })}
          </div>
        </div>
      </section>
    </div>
  );
}
