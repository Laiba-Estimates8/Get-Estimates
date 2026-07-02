import { useScrollRevealProgress } from "../../hooks/useScrollRevealProgress";

const POPULAR_SUB_CATEGORIES = [
  { name: "Main Gate", categoryId: "doors_gate", subCategoryId: "main_gate", image: "/subcategories/main-gate.jpg" },
  { name: "Room Door", categoryId: "doors_gate", subCategoryId: "room_door", image: "/subcategories/room-door.jpg" },
  { name: "Entrance Door", categoryId: "doors_gate", subCategoryId: "entrance_door", image: "/subcategories/entrance-door.jpg" },
  { name: "Railings", categoryId: "railings_and_grills", subCategoryId: "railings", image: "/subcategories/railings.jpg" },
  {
    name: "Safety Grills",
    categoryId: "railings_and_grills",
    subCategoryId: "safety_grills",
    image: "/subcategories/safety-grills.jpg",
  },
  {
    name: "Kitchen Wardrobes",
    categoryId: "wardrobe_panels",
    subCategoryId: "kitchen_wardrobes",
    image: "/subcategories/kitchen-wardrobes.jpg",
  },
  {
    name: "Clothing Wardrobes",
    categoryId: "wardrobe_panels",
    subCategoryId: "clothing_wardrobes",
    image: "/subcategories/clothing-wardrobes.jpg",
  },
  {
    name: "Aluminium Panels",
    categoryId: "wardrobe_panels",
    subCategoryId: "aluminium_panels",
    image: "/subcategories/aluminium-panels.jpg",
  },
  { name: "Kitchen", categoryId: "space_designer", subCategoryId: "kitchen", image: "/subcategories/kitchen.jpg" },
  { name: "Living Room", categoryId: "space_designer", subCategoryId: "living_room", image: "/subcategories/living-room.jpg" },
  { name: "Bedroom", categoryId: "space_designer", subCategoryId: "bedroom", image: "/subcategories/bedroom.jpg" },
  { name: "Bathroom", categoryId: "marble_tiles", subCategoryId: "bathroom", image: "/subcategories/bathroom.jpg" },
];

function subCategoryHref(item) {
  const params = new URLSearchParams({
    category: item.categoryId,
    subcategory: item.subCategoryId,
  });
  return `/inspiration-gallery?${params.toString()}`;
}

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

  return (
    <div ref={outerRef} className="est-cats-outer">
      <section className="est-cats" id="popular" aria-labelledby="est-furn-popular-title">
        <div className="est-cats__inner" style={motionStyle}>
          <div className="est-cats__head">
            <div>
              <p className="est-ways__kicker">Curated collections</p>
              <h2 id="est-furn-popular-title" className="est-cats__title">
                Popular Sub-Categories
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
            {POPULAR_SUB_CATEGORIES.map((item) => (
              <a
                key={item.subCategoryId}
                href={subCategoryHref(item)}
                className="est-cat"
              >
                <div className="est-cat__media" aria-hidden="true">
                  <div className="est-cat__photo-shell">
                    <img
                      className="est-cat__photo"
                      src={item.image}
                      alt=""
                      loading="lazy"
                      draggable="false"
                    />
                  </div>
                </div>
                <span className="est-cat__name">{item.name}</span>
              </a>
            ))}
          </div>
        </div>
      </section>
    </div>
  );
}
