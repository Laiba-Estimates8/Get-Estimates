const unique = (values) => [...new Set(values)];

const MAIN_GATE_TAGS = [
  "Modern Gate", "Modern", "Sleek", "Ultra-Modern", "Minimal", "Minimalistic",
  "Contemporary", "Urban", "Luxury", "Glamorous", "Main Gate", "Residential Gate",
  "Sliding", "Swing", "Powder Coated", "Mild Steel", "Wrought Iron", "Metal",
  "Linear", "Slate", "Geometric", "CNC Design", "Laser Cut", "Fiber Glass",
  "Fluted Glass", "Classic Gate", "Classic", "Royal", "Decorative", "Vintage",
  "Imperial", "Spanish", "Victorian", "Semi-Classic", "Antique", "Arch",
  "Traditional", "Scrollwork",
];

const ROOM_DOOR_TAGS = [
  "Modern Door", "Modern", "Sleek", "Minimal", "Minimalistic", "Contemporary",
  "Luxury", "Wooden", "Timber", "Veneer", "Engineered Wood", "Solid Wood",
  "Laminate", "Flush", "Fluted", "Slatted", "Linear", "Geometric", "Single",
  "French Door", "French", "Glass", "Sliding", "Single Leaf", "Double Leaf",
  "Interior French", "Clear Glass", "Frosted Glass", "Classic Door", "Classic",
  "Traditional", "Royal", "Carved Wooden", "Wood", "Panel Door",
];

const ENTRANCE_DOOR_TAGS = [
  "Solid Wood Doors", "Teak", "Oak", "Walnut", "Mahogany", "Cedar", "Carved",
  "Paneled", "Classic", "Traditional", "Contemporary", "Modern", "Ornamental",
  "Arched", "Laminated", "Handcrafted", "Colonial", "Craftsman", "Antique", "Front",
  "Wrought Iron Doors", "Scrollwork", "Ornate", "Victorian", "Gothic", "Geometric",
  "Grilled", "Decorative", "Mediterranean", "French", "Floral", "Scroll", "Metallic",
  "Luxury", "Royal", "Arabesque", "Wood and Glass Doors", "Glazed", "Frosted",
  "Tinted", "Fluted", "Clear", "Textured", "Minimalist", "Framed", "Sliding",
  "Sidelight", "Elegant", "Wooden", "Transparent", "Double-Height Doors", "Grand",
  "Tall", "Oversized", "Monumental", "Majestic", "Vertical", "Sculptural", "Entrance",
];

const SPACE_TAGS = {
  bedroom: ["Modern", "Minimalist", "Luxury", "Contemporary", "Classic", "Elegant", "Cozy", "Neutral", "Paneled", "Marble Flooring", "Spacious", "Compact", "Artistic", "Glamorous", "Serene"],
  living_room: ["Modern", "Contemporary", "Minimalist", "Luxury", "Classic", "Traditional", "Victorian", "Sophisticated", "Cozy", "Monochrome", "Spacious", "Compact", "Open Plan", "Textured", "Feature Wall", "Interior"],
  dining_room: ["Modern", "Minimalist", "Luxury", "Classic", "Industrial", "Contemporary", "Traditional", "Compact", "Open Plan", "Formal", "Cozy", "Wooden", "Paneling", "Wallpaper", "Centerpiece", "Modular", "Marble", "Elegant", "Spacious", "Bright", "Artistic", "Glamorous", "Serene"],
  kitchen: ["Modern", "Minimalist", "Luxury", "Contemporary", "Classic", "Modular", "Marble", "Wooden", "Elegant", "Cozy", "Spacious", "Compact", "Bright", "Artistic", "Glamorous", "Serene"],
  study_room: ["Modern", "Minimalist", "Contemporary", "Luxury", "Classic", "Scandinavian", "Compact", "Cozy", "Workspace", "Library", "Desk", "Shelving", "Ergonomic", "Organized", "Functional", "Lighting"],
  home_office: ["Modern", "Minimalist", "Luxury", "Compact", "Cozy", "Functional", "Organized", "Workspace", "Bookshelf", "Shelving", "Lighting"],
  office: ["Executive", "Corporate", "Modern", "Minimalist", "Luxury", "Professional", "Ergonomic", "Compact", "Spacious", "Functional", "Organized", "Workspace", "Conference"],
  gaming_room: ["Futuristic", "Neon", "Cyberpunk", "Arcade", "Esports", "Console", "Streaming", "Battle Station", "Dark", "Compact", "Luxury", "Themed", "Multiplayer"],
  restaurant: ["Modern", "Luxury", "Minimalist", "Vintage", "Cafe", "Fine Dining", "Rooftop", "Themed", "Elegant", "Cozy", "Urban", "Tropical", "Mediterranean", "Traditional"],
};

const CEILING_TAGS = [
  "Slatted", "Modern", "Contemporary", "Cove", "Linear", "Layered", "Luxury",
  "Classic", "Multi-tiered", "Linear Profile", "Minimal Design", "Minimalistic",
  "Gypsum", "POP", "Paneled", "Circular Tray", "Flat", "Recessed", "Drop",
  "Border", "Floating", "Double Layered", "Magnetic Track Light", "Rope Light",
  "Round Panel", "Curvilinear",
];

const RAILING_TAGS = [
  "Railings", "Modern Railing", "Minimalist Railing", "MS Railing", "Wrought Iron Railing",
  "Staircase Design", "Terrace Railing", "Balcony Railing", "Glass Stair Railing",
  "Glass Terrace Railing", "Glass Railing", "CNC",
];

const SAFETY_GRILL_TAGS = [
  "Safety Grills", "Safety Grill", "Window Grill", "Iron Grill", "Metal Grill", "Modern Grill",
  "Safety Grill Design", "Window Safety Grill", "Safety Grill Pakistan",
  "CNC Safety Grill", "Wrought Iron Grill",
];

const TAXONOMY = {
  main_gate: { all: MAIN_GATE_TAGS },
  room_door: { all: ROOM_DOOR_TAGS },
  entrance_door: { all: ENTRANCE_DOOR_TAGS },
  doors_gate: {
    main_gate: MAIN_GATE_TAGS,
    room_door: ROOM_DOOR_TAGS,
    entrance_door: ENTRANCE_DOOR_TAGS,
  },
  wardrobe_panels: {
    clothing_wardrobes: ["Clothing Wardrobe", "Closet", "Walk-in", "Built-in", "Sliding Wardrobe", "Modern", "Luxury", "Almirah", "Cupboard", "Wooden", "Aluminum"],
    kitchen_wardrobes: ["Kitchen Cabinets", "Modern", "Cabinets", "Luxury", "Contemporary", "Simple", "Handle less", "Conceal", "Push-to-open", "Recessed", "Glass Front", "Fluted", "Pantry"],
    aluminium_panels: ["Wardrobe Panels", "Aluminum", "Wardrobe Door", "Closet Door", "Almirah Door", "Cupboard Door", "Panel Design", "Minimal", "Modern", "Luxury", "Handle less Panel", "Wooden Panel", "MDF", "Fluted", "Carved", "Molding", "Slated", "Tinted Glass", "Smoked Glass", "Textured Glass", "Frosted Glass", "Mirror", "Sliding"],
  },
  clothing_wardrobe: { all: ["Clothing Wardrobe", "Closet", "Walk-in", "Built-in", "Sliding Wardrobe", "Modern", "Luxury", "Almirah", "Cupboard", "Wooden", "Aluminum"] },
  kitchen_wardrobe: { all: ["Kitchen Cabinets", "Modern", "Cabinets", "Luxury", "Contemporary", "Simple", "Handle less", "Conceal", "Push-to-open", "Recessed", "Glass Front", "Fluted", "Pantry"] },
  aluminum_panel: { all: ["Wardrobe Panels", "Aluminum", "Wardrobe Door", "Closet Door", "Almirah Door", "Cupboard Door", "Panel Design", "Minimal", "Modern", "Luxury", "Handle less Panel", "Wooden Panel", "MDF", "Fluted", "Carved", "Molding", "Slated", "Tinted Glass", "Smoked Glass", "Textured Glass", "Frosted Glass", "Mirror", "Sliding"] },
  space_designer: SPACE_TAGS,
  ceilings: { all: CEILING_TAGS },
  railings: { all: RAILING_TAGS },
  safety_grills: { all: SAFETY_GRILL_TAGS },
  grills: { all: SAFETY_GRILL_TAGS },
  architecture: {
    all: ["Modern", "Minimal", "Minimalistic", "Contemporary", "Luxury", "House", "Elevation", "Villa", "Bungalow", "Façade", "Exterior Design", "House Front", "Double heighted Entrance", "Sandstone", "Classic", "Traditional", "Spanish", "Imperial", "Neo-Classic", "Colonial", "Victorian", "Arches", "Mouldings", "Royal"],
  },
};

export function getInspirationFilterTags(categoryId = "", subCategoryId = "") {
  const normalizedCategoryId = categoryId.trim().toLowerCase().replace(/[\s-]+/g, "_");
  const category = TAXONOMY[normalizedCategoryId];
  if (!category) return [];
  const selected = category[subCategoryId] ?? category.all;
  const labels = selected ?? Object.entries(category).flatMap(([group, tags]) =>
    group === "all" ? tags : [group, ...tags]
  );
  return unique(labels).map((label) => ({
    id: label.trim().toLowerCase().replace(/[\s-]+/g, "_"),
    label,
  }));
}
