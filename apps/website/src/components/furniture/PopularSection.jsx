import { POPULAR_CATEGORIES } from "../../data/furnitureDemo";
import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";
import architectureIcon from "../../assets/home_owner_architecture_icon@3x.png";
import ceilingsIcon from "../../assets/home_owner_ceilings_icon@3x.png";
import doorsGateIcon from "../../assets/home_owner_doors_gate_category_icon@3x.png";
import furnishingIcon from "../../assets/home_owner_furnishing_icon@3x.png";
import marbleTilesIcon from "../../assets/home_owner_marble_tiles_icon.svg";
import railingsIcon from "../../assets/home_owner_safety_grills_icon@3x.png";
import spaceDesignerIcon from "../../assets/home_owner_space_designer_icon@3x.png";
import wardrobePanelsIcon from "../../assets/home_owner_wardrobes_panels_icon@3x.png";
import windowsIcon from "../../assets/home_owner_windows_icon@3x.png";

const CATEGORY_IMAGE_MAP = {
  "Doors & Gate": doorsGateIcon,
  Windows: windowsIcon,
  "Railings & Grills": railingsIcon,
  "Wardrobe & Panels": wardrobePanelsIcon,
  "Space Designer": spaceDesignerIcon,
  Ceilings: ceilingsIcon,
  Architecture: architectureIcon,
  Furnishing: furnishingIcon,
  "Marble & Tiles": marbleTilesIcon,
};

const CATEGORY_ROUTE_MAP = {
  "Doors & Gate": "doors_gate",
  Windows: "windows",
  "Railings & Grills": "railings_and_grills",
  "Wardrobe & Panels": "wardrobe_panels",
  "Space Designer": "space_designer",
  Ceilings: "ceilings",
  Architecture: "architecture",
  Furnishing: "furnishing",
  "Marble & Tiles": "marble_tiles",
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
    `/inspiration-gallery?category=${CATEGORY_ROUTE_MAP[name] ?? "doors_gate"}`;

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
            {POPULAR_CATEGORIES.map((c) => {
              const image = CATEGORY_IMAGE_MAP[c.name] ?? doorsGateIcon;

              return (
                <a
                  key={c.name}
                  href={getCategoryHref(c.name)}
                  className="est-cat"
                >
                  <div className="est-cat__media" aria-hidden="true">
                    <div className="est-cat__photo-shell">
                      <img
                        className="est-cat__photo"
                        src={image}
                        alt=""
                        loading="lazy"
                        draggable="false"
                      />
                    </div>
                  </div>
                  <span className="est-cat__name">{c.name}</span>
                </a>
              );
            })}
          </div>
        </div>
      </section>
    </div>
  );
}
