/**
 * Marketplace bids use four fabricator types (simple matching for security rules).
 *
 * - iron_steel     → Main Gate, Railings & Grills (Iron & Steel fabricators)
 * - aluminum_upvc  → Windows, Aluminum panels (Aluminum & uPVC fabricators)
 * - wood           → Entrance Door, Room Door (Wood fabricators)
 * - ceilings       → Ceilings (Ceilings fabricators)
 */

export type FabricatorTypeId =
  | "iron_steel"
  | "aluminum_upvc"
  | "wood"
  | "ceilings";

export interface BidProjectTaxonomy {
  fabricatorType: FabricatorTypeId;
  fabricatorTypeLabel: string;
}

export const FABRICATOR_TYPE_LABELS: Record<FabricatorTypeId, string> = {
  iron_steel: "Iron & Steel",
  aluminum_upvc: "Aluminum & uPVC",
  wood: "Wood",
  ceilings: "Ceilings",
};

/** Scopes the homeowner app sends when posting to the marketplace. */
const IRON_STEEL_SCOPES = new Set([
  "main_gate",
  "doors_gate",
  "railings_grills",
  "safety_grills",
  "railings",
]);

const ALUMINUM_UPVC_SCOPES = new Set([
  "windows",
  "wardrobe_panels_aluminum",
  "aluminum_panels",
  "aluminum_panel",
]);

const WOOD_SCOPES = new Set([
  "entrance_door",
  "room_door",
]);

const CEILINGS_SCOPES = new Set(["ceilings"]);

function str(value: unknown): string {
  if (value === null || value === undefined) return "";
  return String(value).trim();
}

function normId(value: unknown): string {
  return str(value)
    .toLowerCase()
    .replace(/\s+/g, "_")
    .replace(/-/g, "_");
}

/** Map legacy user `categoryId` to a fabricator type. */
export function fabricatorTypeFromUserCategoryId(
  categoryId: unknown,
): FabricatorTypeId | "" {
  const c = normId(categoryId);
  if (!c) return "";
  if (c === "safety_grills" || c === "doors_gate" || c === "railings_grills") {
    return "iron_steel";
  }
  if (c === "windows" || c === "wardrobe_panels") {
    return "aluminum_upvc";
  }
  if (c === "ceilings") {
    return "ceilings";
  }
  return "";
}

/** Map legacy project `categoryId` to a fabricator type. */
export function fabricatorTypeFromProjectCategoryId(
  categoryId: unknown,
): FabricatorTypeId | "" {
  const c = normId(categoryId);
  if (!c) return "";
  if (c === "safety_grills" || c === "doors_gate" || c === "railings_grills") {
    return "iron_steel";
  }
  if (c === "windows") {
    return "aluminum_upvc";
  }
  if (c === "ceilings") {
    return "ceilings";
  }
  return "";
}

/** Resolve fabricator type from `bid_projects.scope` (and optional payload hints). */
export function resolveFabricatorType(
  data: Record<string, unknown>,
): FabricatorTypeId | "" {
  const existing = normId(data.fabricatorType);
  if (
    existing === "iron_steel" ||
    existing === "aluminum_upvc" ||
    existing === "wood" ||
    existing === "ceilings"
  ) {
    return existing as FabricatorTypeId;
  }

  const scope = normId(data.scope);
  if (IRON_STEEL_SCOPES.has(scope)) return "iron_steel";
  if (ALUMINUM_UPVC_SCOPES.has(scope)) return "aluminum_upvc";
  if (WOOD_SCOPES.has(scope)) return "wood";
  if (CEILINGS_SCOPES.has(scope)) return "ceilings";

  // Generic wardrobe scope: only aluminum panel flow → aluminum fabricators.
  if (scope === "wardrobe_panels") {
    const p = data.estimatePayload;
    if (p && typeof p === "object" && !Array.isArray(p)) {
      const payload = p as Record<string, unknown>;
      const sub = normId(payload.subCategoryId);
      const flow = str(payload.flowLabel).toLowerCase();
      if (
        sub === "aluminum_panel" ||
        flow.includes("aluminum") ||
        flow.includes("aluminium")
      ) {
        return "aluminum_upvc";
      }
    }
  }

  if ("scope" in data || "estimatePayload" in data) {
    return fabricatorTypeFromProjectCategoryId(data.categoryId);
  }

  return fabricatorTypeFromUserCategoryId(data.categoryId);
}

export function resolveBidProjectTaxonomy(
  data: Record<string, unknown>,
): BidProjectTaxonomy | null {
  const fabricatorType = resolveFabricatorType(data);
  if (!fabricatorType) return null;
  return {
    fabricatorType,
    fabricatorTypeLabel: FABRICATOR_TYPE_LABELS[fabricatorType],
  };
}

export function taxonomyNeedsPatch(
  data: Record<string, unknown>,
  taxonomy: BidProjectTaxonomy,
): boolean {
  return (
    str(data.fabricatorType) !== taxonomy.fabricatorType ||
    str(data.fabricatorTypeLabel) !== taxonomy.fabricatorTypeLabel
  );
}
