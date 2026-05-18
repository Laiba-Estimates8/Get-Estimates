/**
 * Room sub-categories for Space Designer and Ceilings (same 12 room types).
 * Aligns with `HomeOwnerCategoryMap.ceilingsSubCategories` and
 * `HomeownerCategoryModulePage` SPACE_DESIGNER_ROOMS.
 */
const BASE_ROOMS = [
  { id: "kitchen", label: "Kitchen" },
  { id: "living_room", label: "Living Room" },
  { id: "bedroom", label: "Bedroom" },
  { id: "home_office", label: "Home Office" },
  { id: "bathroom", label: "Bathroom" },
  { id: "dining_room", label: "Dining Room" },
  { id: "study_room", label: "Study Room" },
  { id: "restaurant", label: "Restaurant" },
  { id: "gaming_room", label: "Gaming Room" },
  { id: "office", label: "Office" },
  { id: "attic", label: "Attic" },
  { id: "toilet", label: "Toilet" },
];

function withFlowKind(flowKind) {
  return BASE_ROOMS.map((r) => ({
    id: r.id,
    label: r.label,
    flowKind,
    flowLabel: r.label,
  }));
}

export const DEFAULT_CEILING_ROOM_SUBCATEGORIES = withFlowKind("ceilings");
export const DEFAULT_SPACE_DESIGNER_ROOM_SUBCATEGORIES = withFlowKind("spaceDesigner");
