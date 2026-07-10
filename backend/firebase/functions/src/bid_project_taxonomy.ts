/**
 * Shared work-category contract for fabricator matching.
 *
 * Only `workCategoryCode` is stored as the authoritative persisted value.
 * Legacy fields such as `fabricatorType`, `fabricatorTypeLabel`, and
 * `fabricatedWorkCategoryCode` are read only as fallbacks while older
 * documents are still being migrated.
 */

export type WorkCategoryCode =
  | "FWC-1"
  | "FWC-2"
  | "FWC-3"
  | "FWC-4";

export type FabricatorTypeId =
  | "iron_steel"
  | "aluminum_upvc"
  | "wood"
  | "ceilings";

export interface BidProjectTaxonomy {
  workCategoryCode: WorkCategoryCode;
}

const WORK_CATEGORY_TO_TYPE: Record<WorkCategoryCode, FabricatorTypeId> = {
  "FWC-1": "aluminum_upvc",
  "FWC-2": "iron_steel",
  "FWC-3": "wood",
  "FWC-4": "ceilings",
};

const FABRICATOR_TYPE_TO_WORK_CATEGORY: Record<FabricatorTypeId, WorkCategoryCode> = {
  aluminum_upvc: "FWC-1",
  iron_steel: "FWC-2",
  wood: "FWC-3",
  ceilings: "FWC-4",
};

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

function normalizeWorkCategoryCode(value: unknown): WorkCategoryCode | "" {
  const code = str(value).toUpperCase();
  if (code === "FWC-1" || code === "FWC-2" || code === "FWC-3" || code === "FWC-4") {
    return code as WorkCategoryCode;
  }
  return "";
}

function workCategoryCodeFromFabricatorType(value: unknown): WorkCategoryCode | "" {
  const normalized = normId(value);
  if (
    normalized === "iron_steel" ||
    normalized === "aluminum_upvc" ||
    normalized === "wood" ||
    normalized === "ceilings"
  ) {
    return FABRICATOR_TYPE_TO_WORK_CATEGORY[normalized as FabricatorTypeId];
  }
  return "";
}

function workCategoryCodeFromUserCategoryId(value: unknown): WorkCategoryCode | "" {
  const categoryId = normId(value);
  if (!categoryId) return "";
  if (categoryId === "safety_grills" || categoryId === "doors_gate" || categoryId === "railings_grills") {
    return "FWC-2";
  }
  if (categoryId === "windows" || categoryId === "wardrobe_panels") {
    return "FWC-1";
  }
  if (categoryId === "ceilings") {
    return "FWC-4";
  }
  return "";
}

function workCategoryCodeFromProjectCategoryId(value: unknown): WorkCategoryCode | "" {
  const categoryId = normId(value);
  if (!categoryId) return "";
  if (categoryId === "safety_grills" || categoryId === "doors_gate" || categoryId === "railings_grills") {
    return "FWC-2";
  }
  if (categoryId === "windows") {
    return "FWC-1";
  }
  if (categoryId === "ceilings") {
    return "FWC-4";
  }
  return "";
}

function workCategoryCodeFromScope(
  data: Record<string, unknown>,
): WorkCategoryCode | "" {
  const scope = normId(data.scope);
  if (IRON_STEEL_SCOPES.has(scope)) return "FWC-2";
  if (ALUMINUM_UPVC_SCOPES.has(scope)) return "FWC-1";
  if (WOOD_SCOPES.has(scope)) return "FWC-3";
  if (CEILINGS_SCOPES.has(scope)) return "FWC-4";

  if (scope === "wardrobe_panels") {
    const payload = data.estimatePayload;
    if (payload && typeof payload === "object" && !Array.isArray(payload)) {
      const payloadMap = payload as Record<string, unknown>;
      const subCategoryId = normId(payloadMap.subCategoryId);
      const flowLabel = str(payloadMap.flowLabel).toLowerCase();
      if (
        subCategoryId === "aluminum_panel" ||
        flowLabel.includes("aluminum") ||
        flowLabel.includes("aluminium")
      ) {
        return "FWC-1";
      }
    }
  }

  return "";
}

export function resolveWorkCategoryCode(
  data: Record<string, unknown>,
): WorkCategoryCode | "" {
  const explicitCode = normalizeWorkCategoryCode(data.workCategoryCode);
  if (explicitCode) return explicitCode;

  const legacyFabricatedCode = normalizeWorkCategoryCode(
    data.fabricatedWorkCategoryCode,
  );
  if (legacyFabricatedCode) return legacyFabricatedCode;

  const legacyTypeCode = workCategoryCodeFromFabricatorType(data.fabricatorType);
  if (legacyTypeCode) return legacyTypeCode;

  const scopedCode = workCategoryCodeFromScope(data);
  if (scopedCode) return scopedCode;

  if ("scope" in data || "estimatePayload" in data) {
    return workCategoryCodeFromProjectCategoryId(data.categoryId);
  }

  return workCategoryCodeFromUserCategoryId(data.categoryId);
}

export function resolveFabricatorType(
  data: Record<string, unknown>,
): FabricatorTypeId | "" {
  const workCategoryCode = resolveWorkCategoryCode(data);
  if (!workCategoryCode) return "";
  return WORK_CATEGORY_TO_TYPE[workCategoryCode];
}

export function resolveBidProjectTaxonomy(
  data: Record<string, unknown>,
): BidProjectTaxonomy | null {
  const workCategoryCode = resolveWorkCategoryCode(data);
  if (!workCategoryCode) return null;
  return {workCategoryCode};
}

export function taxonomyNeedsPatch(
  data: Record<string, unknown>,
  taxonomy: BidProjectTaxonomy,
): boolean {
  return normalizeWorkCategoryCode(data.workCategoryCode) !== taxonomy.workCategoryCode;
}
