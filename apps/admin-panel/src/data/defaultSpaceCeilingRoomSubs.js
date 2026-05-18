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

/**
 * Architecture plot sizes — aligns with Flutter [HomeOwnerExteriorPlotSizesPage] (`_plots`)
 * and inspiration gallery tag `exterior_plot:{id}`.
 */
export const DEFAULT_ARCHITECTURE_PLOT_SUBCATEGORIES = [
  { id: "5_marla", label: "5 Marla", flowKind: "exteriorPlot", flowLabel: "5 Marla" },
  { id: "8_marla", label: "8 Marla", flowKind: "exteriorPlot", flowLabel: "8 Marla" },
  { id: "10_marla", label: "10 Marla", flowKind: "exteriorPlot", flowLabel: "10 Marla" },
  { id: "1_kanal", label: "1 Kanal", flowKind: "exteriorPlot", flowLabel: "1 Kanal" },
  { id: "2_kanal", label: "2 Kanal", flowKind: "exteriorPlot", flowLabel: "2 Kanal" },
];
