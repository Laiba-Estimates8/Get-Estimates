"use strict";
/**
 * Marketplace bids use three fabricator types (simple matching for security rules).
 *
 * - iron_steel     → Main Gate, Railings & Grills (Iron & Steel fabricators)
 * - aluminum_upvc  → Windows, Aluminum panels (Aluminum & uPVC fabricators)
 * - ceilings       → Ceilings (Ceilings fabricators)
 */
Object.defineProperty(exports, "__esModule", { value: true });
exports.FABRICATOR_TYPE_LABELS = void 0;
exports.fabricatorTypeFromCategoryId = fabricatorTypeFromCategoryId;
exports.resolveFabricatorType = resolveFabricatorType;
exports.resolveBidProjectTaxonomy = resolveBidProjectTaxonomy;
exports.taxonomyNeedsPatch = taxonomyNeedsPatch;
exports.FABRICATOR_TYPE_LABELS = {
    iron_steel: "Iron & Steel",
    aluminum_upvc: "Aluminum & uPVC",
    ceilings: "Ceilings",
};
/** Scopes the homeowner app sends when posting to the marketplace. */
const IRON_STEEL_SCOPES = new Set([
    "main_gate",
    "entrance_door",
    "room_door",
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
const CEILINGS_SCOPES = new Set(["ceilings"]);
function str(value) {
    if (value === null || value === undefined)
        return "";
    return String(value).trim();
}
function normId(value) {
    return str(value)
        .toLowerCase()
        .replace(/\s+/g, "_")
        .replace(/-/g, "_");
}
/** Map legacy `categoryId` on a project or user to a fabricator type. */
function fabricatorTypeFromCategoryId(categoryId) {
    const c = normId(categoryId);
    if (!c)
        return "";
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
/** Resolve fabricator type from `bid_projects.scope` (and optional payload hints). */
function resolveFabricatorType(data) {
    const existing = normId(data.fabricatorType);
    if (existing === "iron_steel" ||
        existing === "aluminum_upvc" ||
        existing === "ceilings") {
        return existing;
    }
    const scope = normId(data.scope);
    if (IRON_STEEL_SCOPES.has(scope))
        return "iron_steel";
    if (ALUMINUM_UPVC_SCOPES.has(scope))
        return "aluminum_upvc";
    if (CEILINGS_SCOPES.has(scope))
        return "ceilings";
    // Generic wardrobe scope: only aluminum panel flow → aluminum fabricators.
    if (scope === "wardrobe_panels") {
        const p = data.estimatePayload;
        if (p && typeof p === "object" && !Array.isArray(p)) {
            const payload = p;
            const sub = normId(payload.subCategoryId);
            const flow = str(payload.flowLabel).toLowerCase();
            if (sub === "aluminum_panel" ||
                flow.includes("aluminum") ||
                flow.includes("aluminium")) {
                return "aluminum_upvc";
            }
        }
    }
    return fabricatorTypeFromCategoryId(data.categoryId);
}
function resolveBidProjectTaxonomy(data) {
    const fabricatorType = resolveFabricatorType(data);
    if (!fabricatorType)
        return null;
    return {
        fabricatorType,
        fabricatorTypeLabel: exports.FABRICATOR_TYPE_LABELS[fabricatorType],
    };
}
function taxonomyNeedsPatch(data, taxonomy) {
    return (str(data.fabricatorType) !== taxonomy.fabricatorType ||
        str(data.fabricatorTypeLabel) !== taxonomy.fabricatorTypeLabel);
}
//# sourceMappingURL=bid_project_taxonomy.js.map