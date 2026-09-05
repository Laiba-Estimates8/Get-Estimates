export const MATERIAL_PRICING_V2_VERSION = 2;
export const DEFAULT_GEORGIAN_BAR_PRICE_PER_SQFT = 0;

export const SIMPLE_CATEGORY_PRICING_LINES = Object.freeze([
  { id: "railings.default", label: "Railings", pricePerSqft: 2160 },
  { id: "safety_grills.default", label: "Safety Grills", pricePerSqft: 2160 },
  { id: "railings_grills.default", label: "Railings & Grills (legacy fallback)", pricePerSqft: 2160 },
  { id: "main_gates.default", label: "Main Gates", pricePerSqft: 2160 },
  { id: "ceilings.default", label: "Ceilings", pricePerSqft: 2160 },
]);

/** Keeps required pricing lines present while preserving saved admin values and custom rows. */
export function mergeMaterialPricingLines(lines, requiredLines = SIMPLE_CATEGORY_PRICING_LINES) {
  const saved = Array.isArray(lines) ? lines.filter((row) => row && typeof row === "object") : [];
  const savedById = new Map(saved.map((row) => [String(row.id ?? "").trim(), row]));
  const legacyRailings = savedById.get("railings_grills.default") ?? savedById.get("safety_grills.default");
  const requiredIds = new Set(requiredLines.map((row) => row.id));
  return [
    ...requiredLines.map((fallback) => ({
      ...fallback,
      ...((fallback.id === "railings.default" || fallback.id === "safety_grills.default")
        ? (savedById.get(fallback.id) ?? legacyRailings ?? {})
        : (savedById.get(fallback.id) ?? {})),
      id: fallback.id,
      label: savedById.get(fallback.id)?.label ?? fallback.label,
    })),
    ...saved.filter((row) => {
      const id = String(row.id ?? "").trim();
      return id && !requiredIds.has(id);
    }),
  ];
}

export const FORMULA_TYPES = Object.freeze({
  PERIMETER: "PERIMETER",
  WIDTH_2: "WIDTH_2",
  HEIGHT_2: "HEIGHT_2",
  HEIGHT_4: "HEIGHT_4",
  WIDTH_4: "WIDTH_4",
  HEIGHT_4_WIDTH_2: "HEIGHT_4_WIDTH_2",
  HEIGHT_4_WIDTH_4: "HEIGHT_4_WIDTH_4",
  HEIGHT_1_WIDTH_1: "HEIGHT_1_WIDTH_1",
  HEIGHT_1_WIDTH_2: "HEIGHT_1_WIDTH_2",
  HEIGHT_2_WIDTH_1: "HEIGHT_2_WIDTH_1",
  HEIGHT_2_WIDTH_2: "HEIGHT_2_WIDTH_2",
  MANUAL: "MANUAL",
  CUSTOM: "CUSTOM",
});

export const BRAND_ROWS = [
  { id: "chawla", label: "Chawla" },
  { id: "prime", label: "Prime" },
  { id: "pak_alco", label: "PAK - Alco" },
  { id: "alcon", label: "Alcon" },
  { id: "metallife", label: "Metallife" },
  { id: "metallex", label: "Metallex" },
  { id: "premium", label: "Premium" },
  { id: "pak_altech", label: "PAK - Altech" },
];

export const CANONICAL_ALUMINUM_BRAND_ID = "chawla";

const ALUMINUM_SECTION_IDENTITY_FIELDS = [
  "glazing",
  "gauge",
  "operation",
  "sectionName",
  "sectionRole",
  "formulaRule",
  "formulaType",
  "panelConfiguration",
  "requiresUserInput",
];

const ALUMINUM_COLOR_ADDON_IDENTITY_FIELDS = [
  "addonId",
  "frameColorAddOn",
  "addonType",
  "priceType",
];

function normalizedIdentityValue(value) {
  return value == null ? "" : String(value).trim().toLowerCase();
}

function rowIdentity(row, fields) {
  return fields.map((field) => [field, normalizedIdentityValue(row?.[field])]);
}

export function aluminumSectionRowIdentity(row) {
  return JSON.stringify(rowIdentity(row, ALUMINUM_SECTION_IDENTITY_FIELDS));
}

export function aluminumColorAddonRowIdentity(row) {
  return JSON.stringify(rowIdentity(row, ALUMINUM_COLOR_ADDON_IDENTITY_FIELDS));
}

export function updateEquivalentAluminumRows(rows, targetRow, patch, identityFn) {
  if (!Array.isArray(rows) || !targetRow || typeof targetRow !== "object") return rows;
  const getIdentity = identityFn ?? aluminumSectionRowIdentity;
  const targetIdentity = getIdentity(targetRow);
  return rows.map((row) => (
    getIdentity(row) === targetIdentity ? { ...row, ...patch } : row
  ));
}

export const SINGLE_GAUGES = ["0.9mm", "1.2mm", "1.6mm", "2.0mm"];
export const DOUBLE_GAUGES = ["1.6mm", "2.0mm"];
export const OPERATIONS = ["Sliding", "Fixed", "Hinged"];

export const GEORGIAN_BAR_DESIGNS = [
  { id: "grid_2x2", label: "2 × 2", formulaRule: "Height+Width", formulaType: FORMULA_TYPES.HEIGHT_1_WIDTH_1 },
  { id: "grid_3x3", label: "3 × 3", formulaRule: "2*Height+2*Width", formulaType: FORMULA_TYPES.HEIGHT_2_WIDTH_2 },
  { id: "grid_2x3", label: "2 × 3", formulaRule: "Height+2*Width", formulaType: FORMULA_TYPES.HEIGHT_1_WIDTH_2 },
  { id: "grid_3x2", label: "3 × 2", formulaRule: "2*Height+Width", formulaType: FORMULA_TYPES.HEIGHT_2_WIDTH_1 },
];

export const DEFAULT_COLOR_ADDON_PRICE_TYPES = Object.freeze({
  standard: "PER_SFT",
  premium: "PER_SFT",
});

const ALUMINUM_SINGLE_GROUPS = {
  Sliding: [
    ["DC26", "Outer/track section", "2*Width", FORMULA_TYPES.WIDTH_2, 726],
    ["DC30", "Main sliding frame/sash", "4*Height+2*Width", FORMULA_TYPES.HEIGHT_4_WIDTH_2, 616],
    ["M23", "Interlock/vertical member", "4*Height", FORMULA_TYPES.HEIGHT_4, 354],
    ["M28", "Shutter/member", "4*Height", FORMULA_TYPES.HEIGHT_4, 431],
    ["M24", "Horizontal member", "4*Width", FORMULA_TYPES.WIDTH_4, 420],
    ["D29", "Beading/support", "4*Height+2*Width", FORMULA_TYPES.HEIGHT_4_WIDTH_2, 274],
    ["M24A", "Extra material", "Manual", FORMULA_TYPES.MANUAL, 0, true],
  ],
  Fixed: [
    ["D42", "Fixed frame", "2*(Width+Height)", FORMULA_TYPES.PERIMETER, 218],
    ["D41", "Fixed bead/member", "2*(Width+Height)", FORMULA_TYPES.PERIMETER, 125],
    ["D40", "Optional/extra section", "Manual", FORMULA_TYPES.MANUAL, 0, true],
    ["D41 Extra", "Extra material", "Manual", FORMULA_TYPES.MANUAL, 0, true],
  ],
  Hinged: [
    ["D45A", "Hinged main sash/frame", "4*Height+4*Width", FORMULA_TYPES.HEIGHT_4_WIDTH_4, 167],
    ["D50", "Hinged bead/member", "4*Height+2*Width", FORMULA_TYPES.HEIGHT_4_WIDTH_2, 200],
    ["D46", "Hinge/opening member", "2*Width", FORMULA_TYPES.WIDTH_2, 328],
    ["D52", "Optional/extra section", "Manual", FORMULA_TYPES.MANUAL, 134, true],
    ["D40", "Optional/extra section", "Manual", FORMULA_TYPES.MANUAL, 156, true],
    ["D41", "Optional/extra section", "Manual", FORMULA_TYPES.MANUAL, 67, true],
    ["D45A EXT", "Extra material", "Manual", FORMULA_TYPES.MANUAL, 167, true],
  ],
};

const ALUMINUM_DOUBLE_GROUPS = {
  Sliding: [
    ["DG26/GSL1", "Double glaze outer/track", "2*(Width+Height)", FORMULA_TYPES.PERIMETER, 804],
    ["DG23/GSL2", "Double glaze sash/member", "4*Height+2*Width", FORMULA_TYPES.HEIGHT_4_WIDTH_2, 449],
    ["DG28/GSL4", "Double glaze vertical/member", "2*Height", FORMULA_TYPES.HEIGHT_2, 390],
    ["DG29/GSL5", "Double glaze bead/support", "2*Height+Width", FORMULA_TYPES.HEIGHT_2_WIDTH_1, 253],
  ],
  Fixed: [
    ["DG26/GSL1", "Double glaze outer/track", "2*(Width+Height)", FORMULA_TYPES.PERIMETER, 804],
    ["DG23/GSL2", "Double glaze sash/member", "4*Height+2*Width", FORMULA_TYPES.HEIGHT_4_WIDTH_2, 449],
    ["DG28/GSL4", "Double glaze vertical/member", "2*Height", FORMULA_TYPES.HEIGHT_2, 390],
    ["DG29/GSL5", "Double glaze bead/support", "2*Height+Width", FORMULA_TYPES.HEIGHT_2_WIDTH_1, 253],
  ],
  Hinged: [
    ["DG26/GSL1", "Double glaze outer/track", "2*(Width+Height)", FORMULA_TYPES.PERIMETER, 804],
    ["DG23/GSL2", "Double glaze sash/member", "4*Height+2*Width", FORMULA_TYPES.HEIGHT_4_WIDTH_2, 449],
    ["DG28/GSL4", "Double glaze vertical/member", "2*Height", FORMULA_TYPES.HEIGHT_2, 390],
    ["DG29/GSL5", "Double glaze bead/support", "2*Height+Width", FORMULA_TYPES.HEIGHT_2_WIDTH_1, 253],
  ],
};

const GLASS_6MM_COLORS = [
  ["clear", "Clear"],
  ["brown", "Brown"],
  ["green", "Green"],
  ["blue", "Blue"],
  ["grey", "Grey"],
  ["mercury_brown", "Mercury Brown"],
  ["mercury_green", "Mercury Green"],
  ["mercury_blue", "Mercury Blue"],
  ["mercury_grey", "Mercury Grey"],
];

const GLASS_8MM_COLORS = [
  ["clear", "Clear"],
  ["brown", "Brown"],
  ["green", "Green"],
  ["blue", "Blue"],
  ["grey", "Grey"],
];

const ALUMINUM_COLOR_ROWS = [
  ["white", "White", "Standard Color", "PER_SFT", 0],
  ["black", "Black", "Standard Color", "PER_SFT", 0],
  ["silver", "Silver", "Standard Color", "PER_SFT", 0],
  ["champaign", "Champaign", "Standard Color", "PER_SFT", 0],
  ["wooden", "wooden", "Premium Addon", "PER_SFT", 0],
  ["texture", "texture", "Premium Addon", "PER_SFT", 0],
  ["black_anodizing", "black anodizing", "Premium Addon", "PER_SFT", 0],
];

export function brandIdFromLabel(label) {
  const normalized = String(label ?? "").trim().toLowerCase();
  const row = BRAND_ROWS.find((item) => item.label.toLowerCase() === normalized || item.id === normalized);
  return row?.id ?? normalized.replace(/\s+/g, "_");
}

export function brandLabelFromId(id) {
  const row = BRAND_ROWS.find((item) => item.id === id);
  return row?.label ?? String(id ?? "").replaceAll("_", " ");
}

export function normalizeOperationLabel(raw) {
  const s = String(raw ?? "").trim();
  if (!s) return "";
  if (s.toLowerCase() === "openable") return "Hinged";
  return s;
}

export function normalizeFormulaType(formulaRule, fallback = FORMULA_TYPES.CUSTOM) {
  const s = String(formulaRule ?? "").trim();
  const map = {
    "2*Width": FORMULA_TYPES.WIDTH_2,
    "2 * Width": FORMULA_TYPES.WIDTH_2,
    "2*(Width+Height)": FORMULA_TYPES.PERIMETER,
    "2 * (Width + Height)": FORMULA_TYPES.PERIMETER,
    "2*Height": FORMULA_TYPES.HEIGHT_2,
    "4*Height": FORMULA_TYPES.HEIGHT_4,
    "4*Width": FORMULA_TYPES.WIDTH_4,
    "4*Height+2*Width": FORMULA_TYPES.HEIGHT_4_WIDTH_2,
    "4 * Height + 2 * Width": FORMULA_TYPES.HEIGHT_4_WIDTH_2,
    "4*Height+4*Width": FORMULA_TYPES.HEIGHT_4_WIDTH_4,
    "4 * Height + 4 * Width": FORMULA_TYPES.HEIGHT_4_WIDTH_4,
    "2*Height+Width": FORMULA_TYPES.HEIGHT_2_WIDTH_1,
    "2 * Height + Width": FORMULA_TYPES.HEIGHT_2_WIDTH_1,
    Manual: FORMULA_TYPES.MANUAL,
  };
  return map[s] ?? fallback;
}

export function evaluateFormulaType(formulaType, widthFt, heightFt, formulaRule = "") {
  const w = Number(widthFt) || 0;
  const h = Number(heightFt) || 0;
  switch (formulaType) {
    case FORMULA_TYPES.PERIMETER:
      return 2 * (w + h);
    case FORMULA_TYPES.WIDTH_2:
      return 2 * w;
    case FORMULA_TYPES.HEIGHT_2:
      return 2 * h;
    case FORMULA_TYPES.HEIGHT_4:
      return 4 * h;
    case FORMULA_TYPES.WIDTH_4:
      return 4 * w;
    case FORMULA_TYPES.HEIGHT_4_WIDTH_2:
      return 4 * h + 2 * w;
    case FORMULA_TYPES.HEIGHT_4_WIDTH_4:
      return 4 * h + 4 * w;
    case FORMULA_TYPES.HEIGHT_1_WIDTH_1:
      return h + w;
    case FORMULA_TYPES.HEIGHT_1_WIDTH_2:
      return h + 2 * w;
    case FORMULA_TYPES.HEIGHT_2_WIDTH_1:
      return 2 * h + w;
    case FORMULA_TYPES.HEIGHT_2_WIDTH_2:
      return 2 * h + 2 * w;
    case FORMULA_TYPES.MANUAL:
      return 0;
    case FORMULA_TYPES.CUSTOM:
    default:
      return evaluateFormulaString(formulaRule, w, h);
  }
}

export function evaluateFormulaString(formulaRule, widthFt, heightFt) {
  const raw = String(formulaRule ?? "").replace(/\s+/g, "");
  if (!raw) return 0;
  const expr = raw
    .replaceAll("Width", String(Number(widthFt) || 0))
    .replaceAll("Height", String(Number(heightFt) || 0));
  if (!/^[0-9+\-*/().]+$/.test(expr)) return 0;
  try {
    const value = Function(`"use strict"; return (${expr});`)();
    return Number.isFinite(value) ? value : 0;
  } catch {
    return 0;
  }
}

export function defaultAluminumSectionPricesV2() {
  const rows = [];
  const pushGroup = (brand, glazing, gauge, operation, items) => {
    for (const item of items) {
      const [sectionName, sectionRole, formulaRule, formulaType, sourcePricePerSqft, requiresUserInput = false] = item;
      rows.push({
        brandId: brand.id,
        brand: brand.label,
        glazing,
        gauge,
        operation,
        sectionName,
        sectionRole,
        formulaRule,
        formulaType,
        sourcePricePerSqft,
        pricePerSqft: sourcePricePerSqft,
        active: true,
        requiresUserInput,
        panelConfiguration: null,
        notes: "",
      });
    }
  };

  for (const brand of BRAND_ROWS) {
    for (const gauge of SINGLE_GAUGES) {
      pushGroup(brand, "Single Glaze", gauge, "Sliding", ALUMINUM_SINGLE_GROUPS.Sliding);
      pushGroup(brand, "Single Glaze", gauge, "Fixed", ALUMINUM_SINGLE_GROUPS.Fixed);
      pushGroup(brand, "Single Glaze", gauge, "Hinged", ALUMINUM_SINGLE_GROUPS.Hinged);
    }
    for (const gauge of DOUBLE_GAUGES) {
      pushGroup(brand, "Double Glaze", gauge, "Sliding", ALUMINUM_DOUBLE_GROUPS.Sliding);
      pushGroup(brand, "Double Glaze", gauge, "Fixed", ALUMINUM_DOUBLE_GROUPS.Fixed);
      pushGroup(brand, "Double Glaze", gauge, "Hinged", ALUMINUM_DOUBLE_GROUPS.Hinged);
    }
  }

  return rows;
}

export function defaultAluminumColorAddonRowsV2() {
  const rows = [];
  for (const brand of BRAND_ROWS) {
    for (const [addonId, addonLabel, addonType, priceType, sourcePriceValue] of ALUMINUM_COLOR_ROWS) {
      rows.push({
        brandId: brand.id,
        brand: brand.label,
        addonId,
        frameColorAddOn: addonLabel,
        addonType,
        priceType,
        sourcePriceValue,
        priceValue: sourcePriceValue,
        active: true,
        notes: "",
      });
    }
  }
  return rows;
}

export function defaultGeorgianBarRateRowsV2() {
  const rows = [];
  for (const brand of BRAND_ROWS) {
    for (const design of GEORGIAN_BAR_DESIGNS) {
      rows.push({
        brandId: brand.id,
        brand: brand.label,
        designId: design.id,
        designLabel: design.label,
        formulaRule: design.formulaRule,
        formulaType: design.formulaType,
        sourcePricePerSqft: 0,
        pricePerSqft: 0,
        active: true,
        notes: "",
      });
    }
  }
  return rows;
}

export function defaultGlassRateRowsV2() {
  const rows = [];
  const pushRows = ({ glazing, temperedStatus, gauge, colorGroup, colors, sourcePricePerSft }) => {
    for (const [, glassColor] of colors) {
      const glassCode = glassCodeFromParts({ glazing, temperedStatus, gauge, glassColor });
      rows.push({
        glassCode,
        glazing,
        temperedStatus,
        gauge,
        glassColor,
        colorGroup,
        sourcePricePerSft,
        pricePerSft: sourcePricePerSft,
        active: true,
        notes: "",
      });
    }
  };

  pushRows({
    glazing: "Single Glaze",
    temperedStatus: "Non-Tempered",
    gauge: "6mm",
    colorGroup: "6mm Color Addon",
    colors: GLASS_6MM_COLORS,
    sourcePricePerSft: 380,
  });
  pushRows({
    glazing: "Single Glaze",
    temperedStatus: "Non-Tempered",
    gauge: "8mm",
    colorGroup: "8mm Color Addon",
    colors: GLASS_8MM_COLORS,
    sourcePricePerSft: 0,
  });
  pushRows({
    glazing: "Single Glaze",
    temperedStatus: "Tempered",
    gauge: "6mm",
    colorGroup: "6mm Color Addon",
    colors: GLASS_6MM_COLORS,
    sourcePricePerSft: 380,
  });
  pushRows({
    glazing: "Single Glaze",
    temperedStatus: "Tempered",
    gauge: "8mm",
    colorGroup: "8mm Color Addon",
    colors: GLASS_8MM_COLORS,
    sourcePricePerSft: 0,
  });
  pushRows({
    glazing: "Double Glaze",
    temperedStatus: "Non-Tempered",
    gauge: "6mm + 6mm + 8mm spacer",
    colorGroup: "Double Glaze",
    colors: [["clear", "Clear"]],
    sourcePricePerSft: 0,
  });
  pushRows({
    glazing: "Double Glaze",
    temperedStatus: "Tempered",
    gauge: "6mm + 6mm + 8mm spacer",
    colorGroup: "Double Glaze",
    colors: [["clear", "Clear"]],
    sourcePricePerSft: 0,
  });

  return rows;
}

export function glassCodeFromParts({ glazing, temperedStatus, gauge, glassColor }) {
  const g = String(glazing ?? "").trim().toLowerCase().startsWith("double") ? "DG" : "SG";
  const t = String(temperedStatus ?? "").trim().toLowerCase().startsWith("temp") ? "T" : "NT";
  const color = normalizeGlassColorId(glassColor).toUpperCase();
  const gaugeText = String(gauge ?? "").trim();
  if (g === "DG") {
    return `${g}-${t}-668-${color}`;
  }
  const compactGauge = gaugeText === "8mm" ? "8" : "6";
  return `${g}-${t}-${compactGauge}-${color}`;
}

export function normalizeGlassColorId(raw) {
  const s = String(raw ?? "").trim().toLowerCase();
  if (!s || s === "clear") return "clear";
  const map = {
    "mercury brown": "mercury_brown",
    "mercury green": "mercury_green",
    "mercury blue": "mercury_blue",
    "mercury grey": "mercury_grey",
  };
  if (map[s]) return map[s];
  if (s === "black") return "black";
  if (["brown", "green", "blue", "grey"].includes(s)) return s;
  return "clear";
}

export function normalizePriceType() {
  return "PER_SFT";
}

export function resolvePriceByType(priceType, priceValue, areaSqFt) {
  const value = Number(priceValue) || 0;
  const area = Number(areaSqFt) || 0;
  return value * area;
}

export function findMatchingAluminumSectionRows(rows, criteria) {
  const brandId = brandIdFromLabel(criteria.brandId ?? criteria.brand ?? "");
  const glazing = String(criteria.glazing ?? "").trim();
  const gauge = String(criteria.gauge ?? "").trim();
  const operation = normalizeOperationLabel(criteria.operation ?? "");
  const panelConfiguration = criteria.panelConfiguration ?? null;
  return (Array.isArray(rows) ? rows : []).filter((row) => {
    if (!row || typeof row !== "object") return false;
    if (!row.active) return false;
    if (String(row.brandId ?? "").trim() !== brandId) return false;
    if (String(row.glazing ?? "").trim() !== glazing) return false;
    if (String(row.gauge ?? "").trim() !== gauge) return false;
    if (normalizeOperationLabel(row.operation ?? "") !== operation) return false;
    const rowPanel = row.panelConfiguration ?? null;
    if (rowPanel != null && panelConfiguration != null && String(rowPanel).trim() !== String(panelConfiguration).trim()) {
      return false;
    }
    return true;
  });
}

export function findMatchingColorAddonRow(rows, brandId, addonLabel) {
  const normalizedBrandId = brandIdFromLabel(brandId);
  const normalizedAddon = String(addonLabel ?? "").trim().toLowerCase();
  return (Array.isArray(rows) ? rows : []).find((row) => {
    if (!row || typeof row !== "object") return false;
    if (!row.active) return false;
    if (String(row.brandId ?? "").trim() !== normalizedBrandId) return false;
    return String(row.frameColorAddOn ?? row.addonId ?? "").trim().toLowerCase() === normalizedAddon;
  }) ?? null;
}

export function findMatchingGlassRow(rows, criteria) {
  const targetCode = String(criteria.glassCode ?? "").trim();
  if (targetCode) {
    const byCode = (Array.isArray(rows) ? rows : []).find((row) => row && row.active && String(row.glassCode ?? "").trim() === targetCode);
    if (byCode) return byCode;
  }

  const glazing = String(criteria.glazing ?? "").trim();
  const temperedStatus = String(criteria.temperedStatus ?? "").trim();
  const gauge = String(criteria.gauge ?? "").trim();
  const glassColor = normalizeGlassColorId(criteria.glassColor ?? "");
  return (Array.isArray(rows) ? rows : []).find((row) => {
    if (!row || typeof row !== "object" || !row.active) return false;
    if (String(row.glazing ?? "").trim() !== glazing) return false;
    if (String(row.temperedStatus ?? "").trim() !== temperedStatus) return false;
    if (String(row.gauge ?? "").trim() !== gauge) return false;
    if (normalizeGlassColorId(row.glassColor) !== glassColor) return false;
    return true;
  }) ?? null;
}

export function findMatchingGeorgianBarRow(rows, brandId, designId) {
  const normalizedBrandId = brandIdFromLabel(brandId);
  const normalizedDesignId = String(designId ?? "").trim().toLowerCase();
  return (Array.isArray(rows) ? rows : []).find((row) => {
    if (!row || typeof row !== "object" || !row.active) return false;
    if (String(row.brandId ?? "").trim() !== normalizedBrandId) return false;
    return String(row.designId ?? "").trim().toLowerCase() === normalizedDesignId;
  }) ?? null;
}
