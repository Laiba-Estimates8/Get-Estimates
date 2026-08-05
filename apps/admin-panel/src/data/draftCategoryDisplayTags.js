function options(value) {
  return [...new Set(
    String(value ?? "")
      .split("|")
      .map((item) => item.trim())
      .filter(Boolean),
  )];
}

function group(label, value, includeLabel = true) {
  return Object.freeze({
    label,
    options: Object.freeze(options(includeLabel ? `${label}|${value}` : value)),
  });
}

const CATEGORY_TAG_GROUPS = Object.freeze({
  main_gate: Object.freeze([
    group("Modern Gate", "Modern|Sleek|Ultra-Modern|Minimal|Minimalistic|Contemporary|Urban|Luxury|Glamorous|Main Gate|Residential Gate|Sliding|Swing|Powder Coated|Mild Steel|Wrought Iron|Metal|Linear|Slate|Geometric|CNC Design|Laser Cut|Fiber Glass|Fluted Glass"),
    group("Classic Gate", "Classic|Royal|Decorative|Vintage|Imperial|Spanish|Victorian|Semi-Classic|Antique|Arch|Traditional|Scrollwork|Laser Cut|Glamorous|Main Gate|Residential Gate|Sliding|Swing|Powder Coated|Wrought Iron|Metal|Fiber Glass|Fluted Glass"),
  ]),
  room_door: Object.freeze([
    group("Modern Door", "Modern|Sleek|Minimal|Minimalistic|Contemporary|Luxury|Wooden|Timber|Veneer|Engineered Wood|Solid Wood|Laminate|Flush|Fluted|Slatted|Linear|Geometric|Single"),
    group("French Door", "French|Minimal|Minimalistic|Luxury|Wooden|Glass|Sliding|Single Leaf|Double Leaf|Interior French|Clear Glass|Frosted Glass"),
    group("Classic Door", "Classic|Traditional|Luxury|Royal|Carved Wooden|Wood|Panel Door|Timber|Veneer|Engineered Wood|Solid Wood"),
  ]),
  entrance_door: Object.freeze([
    group("Solid Wood Doors", "Teak|Oak|Walnut|Mahogany|Cedar|Carved|Paneled|Classic|Traditional|Contemporary|Modern|Ornamental|Arched|Laminated|Handcrafted|Colonial|Craftsman|Antique|Front"),
    group("Wrought Iron Doors", "Scrollwork|Ornate|Victorian|Gothic|Geometric|Grilled|Decorative|Arched|Antique|Mediterranean|French|Floral|Scroll|Metallic|Luxury|Royal|Arabesque|Front"),
    group("Wood and Glass Doors", "Glazed|Frosted|Tinted|Fluted|Clear|Textured|Contemporary|Modern|Minimalist|Paneled|Framed|Sliding|Sidelight|Elegant|Wooden|Transparent|Front"),
    group("Double-Height Doors", "Grand|Tall|Oversized|Monumental|Majestic|Vertical|Luxury|Modern|Contemporary|Paneled|Arched|Sculptural|Minimalist|Wooden|Metallic|Glazed|Entrance|Front"),
  ]),
  clothing_wardrobe: Object.freeze([
    group("Clothing Wardrobe", "Closet|Walk-in|Built-in|Sliding Wardrobe|Modern|Luxury|Almirah|Cupboard|Wooden|Aluminum"),
  ]),
  kitchen_wardrobe: Object.freeze([
    group("Kitchen Cabinets", "Modern|Cabinets|Luxury|Contemporary|Simple|Handle less|Conceal|Push-to-open|Recessed|Glass Front|Fluted|Pantry"),
  ]),
  aluminum_panel: Object.freeze([
    group("Wardrobe Panels", "Aluminum|Wardrobe Door|Closet Door|Almirah Door|Cupboard Door|Panel Design|Minimal|Modern|Luxury|Handle less Panel|Wooden Panel|MDF|Fluted|Carved|Molding|Slated|Tinted Glass|Smoked Glass|Textured Glass|Frosted Glass|Mirror|Sliding"),
  ]),
  architecture: Object.freeze([
    group("Modern", "Modern|Minimal|Minimalistic|Contemporary|Luxury|House|Elevation|Villa|Bungalow|Façade|Exterior Design|House Front|Double heighted Entrance|Sandstone"),
    group("Classic", "Classic|Traditional|Luxury|Spanish|Imperial|Neo-Classic|Colonial|Victorian|Arches|Mouldings|House|Elevation|Villa|Bungalow|Royal|Façade|Exterior Design|House Front|Double heighted Entrance|Sandstone"),
  ]),
  railings: Object.freeze([
    group("Railings", "Modern Railing|Minimalist Railing|MS Railing|Wrought Iron Railing|Staircase Design|Terrace Railing|Balcony Railing|Glass Stair Railing|Glass Terrace Railing|Glass Railing|CNC"),
  ]),
  safety_grills: Object.freeze([
    group("Safety Grills", "Safety Grill|Window Grill|Iron Grill|Metal Grill|Modern Grill|Safety Grill Design|Window Safety Grill|Safety Grill Pakistan|CNC Safety Grill|Wrought Iron Grill"),
  ]),
  ceilings: Object.freeze([
    group(
      "Ceiling Tags",
      "Slatted|Modern|Contemporary|Cove|Linear|Layered|Luxury|Classic|Multi-tiered|Linear Profile|Minimal Design|Minimalistic|Gypsum|POP|Paneled|Circular Tray|Flat|Recessed|Drop|Border|Floating|Double Layered|Magnetic Track Light|Rope Light|Round Panel|Curvilinear|Wood False Ceiling|Floating Wood Ceiling|Coffered Ceiling|Tray Ceiling|Geometric Ceiling",
      false,
    ),
  ]),
});

const SPACE_DESIGNER_TAG_GROUPS = Object.freeze({
  bedroom: Object.freeze([group("Bedroom", "Modern|Minimalist|Luxury|Contemporary|Classic|Elegant|Cozy|Neutral|Paneled|Marble Flooring|Spacious|Compact|Artistic|Glamorous|Serene", false)]),
  bathroom: Object.freeze([
    group(
      "Bathroom",
      "Modern|Minimalist|Luxury|Contemporary|Classic|Compact|Spa|Wet room|Marble|Vanity|Bathtub|Shower|Sanitaryware|Tiles|Monochrome|Biophilic|Accessible|Powder room|Cloakroom|Floating",
      false,
    ),
  ]),
  toilet: Object.freeze([
    group(
      "Toilet",
      "Modern|Minimalist|Luxury|Contemporary|Classic|Scandinavian|Compact|Spa|Wet room|Marble|Vanity|Sanitaryware|Tiles|Monochrome|Biophilic|Accessible",
      false,
    ),
  ]),
  living_room: Object.freeze([group("Living Room", "Modern|Contemporary|Minimalist|Luxury|Classic|Traditional|Victorian|Sophisticated|Cozy|Monochrome|Spacious|Compact|Open Plan|Textured|Feature Wall|Interior", false)]),
  dining_room: Object.freeze([group("Dining Room", "Modern|Minimalist|Luxury|Classic|Industrial|Contemporary|Traditional|Compact|Open Plan|Formal|Cozy|Wooden|Paneling|Wallpaper|Centerpiece|Modular|Marble|Elegant|Spacious|Bright|Artistic|Glamorous|Serene", false)]),
  kitchen: Object.freeze([group("Kitchen", "Modern|Minimalist|Luxury|Contemporary|Classic|Modular|Marble|Wooden|Elegant|Cozy|Spacious|Compact|Bright|Artistic|Glamorous|Serene", false)]),
  study_room: Object.freeze([group("Study Room", "Modern|Minimalist|Contemporary|Luxury|Classic|Scandinavian|Compact|Cozy|Workspace|Library|Desk|Shelving|Ergonomic|Organized|Functional|Lighting", false)]),
  home_office: Object.freeze([group("Home Office", "Modern|Minimalist|Luxury|Compact|Cozy|Functional|Organized|Workspace|Bookshelf|Shelving|Lighting", false)]),
  office_room: Object.freeze([group("Office Room", "Executive|Corporate|Modern|Minimalist|Luxury|Professional|Ergonomic|Compact|Spacious|Functional|Organized|Workspace|Conference", false)]),
  gaming_room: Object.freeze([group("Gaming Room", "Futuristic|Neon|Cyberpunk|Arcade|Esports|Console|Streaming|Battle Station|Dark|Compact|Luxury|Themed|Multiplayer", false)]),
  restaurant: Object.freeze([group("Restaurant", "Modern|Luxury|Minimalist|Vintage|Cafe|Fine Dining|Rooftop|Themed|Elegant|Cozy|Urban|Tropical|Mediterranean|Traditional", false)]),
});

function key(value) {
  return String(value ?? "")
    .trim()
    .toLowerCase()
    .replace(/&/g, "and")
    .replace(/[^a-z0-9]+/g, "_")
    .replace(/^_+|_+$/g, "");
}

const SPACE_DESIGNER_ALIASES = Object.freeze({
  bedroom: "bedroom",
  bathroom: "bathroom",
  living: "living_room",
  living_room: "living_room",
  dining: "dining_room",
  dining_room: "dining_room",
  kitchen: "kitchen",
  study: "study_room",
  study_room: "study_room",
  home_office: "home_office",
  office: "office_room",
  office_room: "office_room",
  gaming: "gaming_room",
  gaming_room: "gaming_room",
  restaurant: "restaurant",
  toilet: "toilet",
});

function allGroups() {
  return [
    ...Object.values(CATEGORY_TAG_GROUPS).flat(),
    ...Object.values(SPACE_DESIGNER_TAG_GROUPS).flat(),
  ];
}

const ALL_MANAGED_TAG_KEYS = new Set(
  allGroups().flatMap((item) => item.options).map((item) => key(item)),
);

export function draftCategoryDisplayTagGroups(promotedCategoryId, subCategoryId = "", subCategoryLabel = "") {
  const normalizedCategoryId = key(promotedCategoryId);
  if (normalizedCategoryId === "grill" || normalizedCategoryId === "grills") {
    return CATEGORY_TAG_GROUPS.safety_grills;
  }
  if (normalizedCategoryId !== "space_designer") {
    return CATEGORY_TAG_GROUPS[normalizedCategoryId] ?? [];
  }

  const roomKey = SPACE_DESIGNER_ALIASES[key(subCategoryId)] || SPACE_DESIGNER_ALIASES[key(subCategoryLabel)];
  return SPACE_DESIGNER_TAG_GROUPS[roomKey] ?? [];
}

export function removeManagedDraftCategoryTags(tags) {
  return (Array.isArray(tags) ? tags : []).filter((tag) => !ALL_MANAGED_TAG_KEYS.has(key(tag)));
}

export function retainDraftTagsForCategory(tags, promotedCategoryId, subCategoryId = "", subCategoryLabel = "") {
  const groups = draftCategoryDisplayTagGroups(promotedCategoryId, subCategoryId, subCategoryLabel);
  if (!groups.length) return Array.isArray(tags) ? tags : [];
  const allowed = new Set(groups.flatMap((item) => item.options).map((item) => key(item)));
  return (Array.isArray(tags) ? tags : []).filter(
    (tag) => !ALL_MANAGED_TAG_KEYS.has(key(tag)) || allowed.has(key(tag)),
  );
}

export function selectedDraftCategoryTags(tags, promotedCategoryId, subCategoryId = "", subCategoryLabel = "") {
  const groups = draftCategoryDisplayTagGroups(promotedCategoryId, subCategoryId, subCategoryLabel);
  const allowed = new Set(groups.flatMap((item) => item.options).map((item) => key(item)));
  return (Array.isArray(tags) ? tags : []).filter((tag) => allowed.has(key(tag)));
}

export function toggleDraftCategoryTag(tags, selectedTag) {
  const values = Array.isArray(tags) ? tags : [];
  const selectedKey = key(selectedTag);
  const exists = values.some((tag) => key(tag) === selectedKey);
  if (exists) return values.filter((tag) => key(tag) !== selectedKey);
  return [...values, selectedTag];
}

export function hasDraftCategoryTag(tags, selectedTag) {
  const selectedKey = key(selectedTag);
  return (Array.isArray(tags) ? tags : []).some((tag) => key(tag) === selectedKey);
}
