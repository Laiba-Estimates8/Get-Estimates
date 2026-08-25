/**
 * Recomputes windows marketplace "budget" PKR from bid_projects.estimatePayload
 * using the same rules as the homeowner app (WindowEstimateMaterialPricing + MaterialPricingDoc).
 * Used when Firestore still has the legacy placeholder estimatedAmountByApp (85000).
 */

import {
  findMatchingAluminumSectionRows,
  findMatchingColorAddonRow,
  findMatchingGlassRow,
  glassCodeFromParts,
  normalizeGlassColorId,
  resolvePriceByType,
} from "./materialPricingV2.js";

const AL_FRAME_COLORS = [
  "White",
  "Black",
  "Silver",
  "Champaign",
  "Wooden",
  "Texture",
  "Black Anodize",
  "Custom color",
];
const UPVC_FRAME_COLORS = ["White", "Black", "Grey", "Wooden"];
const GLASS_8MM = ["Clear", "Brown", "Green", "Blue", "Grey"];

function parseFeet(raw) {
  const cleaned = String(raw ?? "")
    .trim()
    .toLowerCase()
    .replace(/ft/g, "");
  const match = /(\d+(\.\d+)?)/.exec(cleaned);
  const value = match ? Number(match[1]) : NaN;
  if (Number.isNaN(value) || value <= 0) return 0;
  return value;
}

function glazingIndex(w) {
  const raw = w.glazing_index;
  if (typeof raw === "number" && !Number.isNaN(raw)) return raw;
  const p = parseInt(String(raw ?? ""), 10);
  return Number.isNaN(p) ? 0 : p;
}

function openingKind(w) {
  const raw = String(w.window_type_id ?? w.windowTypeId ?? "")
    .toLowerCase();
  if (raw.includes("hinge")) return "hinged";
  if (raw.includes("fixed")) return "fixed";
  return "sliding";
}

function hasMesh(w) {
  const raw = w.has_mesh ?? w.mesh;
  if (typeof raw === "boolean") return raw;
  const s = String(raw ?? "").toLowerCase();
  return s === "true" || s === "yes" || s === "1";
}

function hasGeorgianBar(w) {
  const raw = w.is_georgian_bar_enabled ?? w.isGeorgianBarEnabled ?? w.georgianBar;
  if (typeof raw === "boolean") return raw;
  const s = String(raw ?? "").trim().toLowerCase();
  return s === "true" || s === "yes" || s === "1";
}

function frameColorLabel(w, materialType) {
  const idx = w.frame_color_index;
  const i = typeof idx === "number" ? idx : parseInt(String(idx ?? ""), 10);
  if (Number.isNaN(i) || i < 0) return "—";
  if (materialType === "Aluminum") {
    if (i >= AL_FRAME_COLORS.length) return "—";
    return AL_FRAME_COLORS[i];
  }
  if (i >= UPVC_FRAME_COLORS.length) return "—";
  return UPVC_FRAME_COLORS[i];
}

function glassColorLabel(w) {
  const idx = w.glass_color_index;
  const i = typeof idx === "number" ? idx : parseInt(String(idx ?? ""), 10);
  if (i < 0) return "Clear";
  const thick = String(w.glass_thickness ?? "").trim();
  if (thick === "8mm" && i < GLASS_8MM.length) return GLASS_8MM[i];
  return "Clear";
}

function estimateWithGlassColorForPricing(w) {
  return { ...w, glass_color: glassColorLabel(w) };
}

function normalizeUpvcMaterialOrigin(raw) {
  const t = String(raw ?? "").trim();
  if (!t) return "";
  const legacy = {
    Belgium: "Belgium (Decqunike)",
    Germany: "German (Veka)",
    Turkey: "Turkey (Wintech)",
    India: "Pakistan",
  };
  if (legacy[t]) return legacy[t];
  const opts = [
    "Belgium (Decqunike)",
    "German (Veka)",
    "Turkey (Wintech)",
    "China",
    "Pakistan",
  ];
  if (opts.includes(t)) return t;
  return opts[0];
}

function upvcOriginToBrandKey(materialOrigin) {
  const n = normalizeUpvcMaterialOrigin(materialOrigin);
  const m = {
    "Belgium (Decqunike)": "belgium_deceuninck",
    "German (Veka)": "germany_veka",
    "Turkey (Wintech)": "turkey_wintech",
    China: "china",
    Pakistan: "pakistan",
  };
  return m[n] ?? "belgium_deceuninck";
}

function aluminumCompanyToBrandId(label) {
  const t = String(label ?? "").trim();
  const map = {
    Chawla: "chawla",
    Prime: "prime",
    "PAK - Alco": "pak_alco",
    Alcon: "alcon",
    Metallife: "metallife",
    Metallex: "metallex",
    Premium: "premium",
    "PAK - Altech": "pak_altech",
  };
  return map[t] ?? "chawla";
}

function firstNonEmptyMaterialOrigin(windowEstimates) {
  for (const r of windowEstimates) {
    const m = String(r.material_origin ?? "").trim();
    if (m) return m;
  }
  return null;
}

function selectedBrandKeyForWindows(materialType, windowEstimates) {
  if (!windowEstimates.length) return null;
  const mt = materialType.trim().toLowerCase();
  if (mt === "upvc") {
    const o = firstNonEmptyMaterialOrigin(windowEstimates);
    if (!o) return null;
    return upvcOriginToBrandKey(o);
  }
  for (const r of windowEstimates) {
    const c = String(r.company ?? "").trim();
    if (c) return aluminumCompanyToBrandId(c);
  }
  return null;
}

function areaSqFt(w) {
  const wf = parseFeet(w.width ?? w.widthText ?? "");
  const hf = parseFeet(w.height ?? w.heightText ?? "");
  return wf * hf;
}

function readGlassPricing(glassPricing, path, fallback = 0) {
  let cur = glassPricing;
  for (const p of path) {
    if (cur == null || typeof cur !== "object") return fallback;
    cur = cur[p];
  }
  if (typeof cur === "number" && !Number.isNaN(cur)) return cur;
  return fallback;
}

function isGlassTempered(glassTypeRaw) {
  const s = String(glassTypeRaw ?? "").toLowerCase();
  if (s.includes("non") && s.includes("tamper")) return false;
  return s.includes("tamper");
}

function createDocHelpers(merged) {
  const baseInstallationFeePkr = Number(merged.baseInstallationFeePkr ?? 0) || 0;
  const hardwarePkrSqft = Number(merged.hardwarePkrSqft ?? 80) || 0;
  const labourPkrSqft = Number(merged.labourPkrSqft ?? 80) || 0;
  const aluminumFrameDiscountPercent = Math.min(
    100,
    Math.max(
      0,
      Number(
        merged.aluminumFrameDiscountPercent ??
          merged.companyDiscountPercent ??
          merged.discountPercent ??
          0,
      ) || 0,
    ),
  );
  const aluminumBrandDiscounts = merged.aluminumBrandDiscounts && typeof merged.aluminumBrandDiscounts === "object"
    ? merged.aluminumBrandDiscounts
    : {};
  const meshZigzagHingedPkrSqft = Number(merged.meshZigzagHingedPkrSqft ?? 750) || 0;
  const georgianBarPkrSqft = Number(merged.georgianBarPkrSqft ?? 0) || 0;
  const glassPricing = merged.glassPricing && typeof merged.glassPricing === "object" ? merged.glassPricing : {};
  const aluminumRates =
    merged.aluminumRates && typeof merged.aluminumRates === "object" ? merged.aluminumRates : {};
  const aluminumColorAddons =
    merged.aluminumColorAddons && typeof merged.aluminumColorAddons === "object"
      ? merged.aluminumColorAddons
      : {};
  const aluminumSectionPricesV2 = Array.isArray(merged.aluminumSectionPricesV2) ? merged.aluminumSectionPricesV2 : [];
  const aluminumColorAddonRowsV2 = Array.isArray(merged.aluminumColorAddonRowsV2)
    ? merged.aluminumColorAddonRowsV2
    : [];
  const glassRateRowsV2 = Array.isArray(merged.glassRateRowsV2) ? merged.glassRateRowsV2 : [];
  const upvcPricing = merged.upvcPricing && typeof merged.upvcPricing === "object" ? merged.upvcPricing : {};

  const linesById = {};
  const lines = Array.isArray(merged.lines) ? merged.lines : [];
  for (const item of lines) {
    if (item && typeof item === "object") {
      const id = String(item.id ?? "").trim();
      if (id) linesById[id] = Number(item.pricePerSqft ?? 0) || 0;
    }
  }

  function rateFor(id) {
    return linesById[id] ?? 0;
  }

  function aluminumWindowFramePkrSqft(brandId, gi, gaugeKey) {
    const gk = gi === 1 ? "double" : "single";
    const g = String(gaugeKey ?? "").trim();
    const brand = aluminumRates[brandId];
    if (!brand || typeof brand !== "object") return 0;
    const byG = brand[gk];
    if (!byG || typeof byG !== "object") return 0;
    const direct = byG[g];
    return typeof direct === "number" ? direct : 0;
  }

  function aluminumFinishAddonPkrSqft(frameColorLabel, gi) {
    const gk = gi === 1 ? "double" : "single";
    const idMap = { Wooden: "wooden", Texture: "texture", "Black Anodize": "anodizing" };
    const id = idMap[String(frameColorLabel ?? "").trim()] ?? "";
    if (!id) return 0;
    const row = aluminumColorAddons[id];
    if (!row || typeof row !== "object") return 0;
    const v = row[gk];
    return typeof v === "number" ? v : 0;
  }

  function upvcWindowFramePkrSqft(brandKey, gi, frameWidth, openingKindStr) {
    const gk = gi === 1 ? "double" : "single";
    const fw = String(frameWidth ?? "").trim();
    const ok = String(openingKindStr ?? "").trim().toLowerCase();
    const brand = upvcPricing[brandKey];
    if (!brand || typeof brand !== "object") return 0;
    const byG = brand[gk];
    if (!byG || typeof byG !== "object") return 0;
    const byP = byG[fw];
    if (!byP || typeof byP !== "object") return 0;
    const v = byP[ok];
    return typeof v === "number" ? v : 0;
  }

  function upvcLegacyLineFramePkrSqft(gi) {
    const id = gi === 1 ? "windows.upvc.double" : "windows.upvc.single";
    const r = rateFor(id);
    return r > 0 ? r : 0;
  }

function operationLabelFromEstimate(estimate) {
  const kind = openingKind(estimate);
  if (kind === "fixed") return "Fixed";
  if (kind === "hinged") return "Hinged";
  return "Sliding";
}

  function aluminumSectionTotalV2(estimate, brandKey, areaSqFtValue) {
    if (!aluminumSectionPricesV2.length) return 0;
    const glazing = glazingIndex(estimate) === 1 ? "Double Glaze" : "Single Glaze";
    const gauge = String(estimate.gauge ?? "0.9mm").trim();
    const operation = operationLabelFromEstimate(estimate);
    const panelConfiguration = estimate.panelConfiguration ?? estimate.panel_configuration ?? null;
      const matchedRows = findMatchingAluminumSectionRows(aluminumSectionPricesV2, {
      brandId: brandKey,
      glazing,
      gauge,
      operation,
      panelConfiguration,
    });

    let total = 0;
    for (const row of matchedRows) {
      if (!row.active) continue;
      if (row.requiresUserInput || String(row.formulaType ?? "").trim() === "MANUAL") continue;
      const pricePerSqft = Number(
        row.pricePerSqft ?? row.sourcePricePerSqft ?? row.pricePerRft ?? row.sourcePricePerRft ?? 0,
      ) || 0;
      total += areaSqFtValue * pricePerSqft;
    }

    const frameColorRow = findMatchingColorAddonRow(
      aluminumColorAddonRowsV2,
      brandKey,
      frameColorLabel(estimate, "Aluminum"),
    );
    if (frameColorRow) {
      total += resolvePriceByType(
        frameColorRow.priceType,
        frameColorRow.priceValue ?? frameColorRow.sourcePriceValue ?? 0,
        areaSqFtValue,
      );
    }

    return total;
  }

  function glassTotalV2(estimate, materialType, areaSqFtValue) {
    if (!glassRateRowsV2.length || String(materialType ?? "").toLowerCase() !== "aluminum") {
      return 0;
    }
    const glazing = glazingIndex(estimate) === 1 ? "Double Glaze" : "Single Glaze";
    const temperedStatus = isGlassTempered(estimate.glass_type) ? "Tempered" : "Non-Tempered";
    const gauge = glazing === "Double Glaze"
      ? "6mm + 6mm + 8mm spacer"
      : (String(estimate.glass_thickness ?? "").trim() === "8mm" ? "8mm" : "6mm");
    const glassColor = normalizeGlassColorId(estimateWithGlassColorForPricing(estimate).glass_color);
    const code = glassCodeFromParts({ glazing, temperedStatus, gauge, glassColor });
    const row = findMatchingGlassRow(glassRateRowsV2, {
      glassCode: code,
      glazing,
      temperedStatus,
      gauge,
      glassColor,
    });
    const value = Number(row?.pricePerSft ?? row?.sourcePricePerSft ?? 0) || 0;
    return value > 0 ? value * areaSqFtValue : 0;
  }

  function georgianBarTotalV2(estimate) {
    if (glazingIndex(estimate) !== 1 || !hasGeorgianBar(estimate)) return 0;
    return georgianBarPkrSqft * areaSqFt(estimate);
  }

  function windowClearGlassPkrSqft(materialType, w) {
    const gi = glazingIndex(w);
    const tempered = isGlassTempered(w.glass_type);
    const branch = tempered ? "tampered" : "nonTampered";
    const gt = String(w.glass_thickness ?? "").trim();
    const mat = String(materialType ?? "").toLowerCase();
    if (gi === 0) {
      if (gt === "8mm") {
        return readGlassPricing(glassPricing, ["clear", branch, "single", "8mm"]);
      }
      return readGlassPricing(glassPricing, ["clear", branch, "single", "6mm"]);
    }
    if (gi === 1) {
      if (mat === "aluminum") {
        return readGlassPricing(glassPricing, ["clear", branch, "double", "6_6_8sp_aluminum"]);
      }
      const lower = gt.toLowerCase();
      if (lower.includes("8mm") && lower.includes("10mm") && lower.includes("6mm") && lower.includes("+")) {
        return readGlassPricing(glassPricing, ["clear", branch, "double", "6_8_10sp_upvc"]);
      }
      return readGlassPricing(glassPricing, ["clear", branch, "double", "6_6_10sp_upvc"]);
    }
    return readGlassPricing(glassPricing, ["clear", branch, "single", "6mm"]);
  }

  function windowGlassColorAddonPkrSqft(w) {
    const wGlass = estimateWithGlassColorForPricing(w);
    const cid = normalizeGlassColorId(wGlass.glass_color);
    if (cid === "clear" || cid === "black") return 0;
    const tempered = isGlassTempered(w.glass_type);
    const branch = tempered ? "tampered" : "nonTampered";
    const gt = String(w.glass_thickness ?? "").trim();
    const allowed8 = new Set(["brown", "green", "blue", "grey"]);
    if (gt === "8mm") {
      if (!allowed8.has(cid)) return 0;
      return readGlassPricing(glassPricing, ["colorAddons", "8mm", branch, cid]);
    }
    const allowed = new Set([
      "brown",
      "green",
      "blue",
      "grey",
      "mercury_brown",
      "mercury_green",
      "mercury_blue",
      "mercury_grey",
    ]);
    if (!allowed.has(cid)) return 0;
    return readGlassPricing(glassPricing, ["colorAddons", "6mm", branch, cid]);
  }

  function totalPkrForBrand(materialType, estimate, brandKey, area, mesh) {
    const gi = glazingIndex(estimate);
    const gauge = String(estimate.gauge ?? "0.9mm").trim();
    const frameW = String(estimate.frame_width ?? "60mm").trim();
    const opening = openingKind(estimate);
    const wGlass = estimateWithGlassColorForPricing(estimate);

    let frame = 0;
    if (materialType === "Aluminum") {
      frame = aluminumSectionTotalV2(estimate, brandKey, area);
      if (frame <= 0) {
        frame += aluminumWindowFramePkrSqft(brandKey, gi, gauge) * area;
        frame += aluminumFinishAddonPkrSqft(frameColorLabel(estimate, materialType), gi) * area;
      }
    } else {
      frame = upvcWindowFramePkrSqft(brandKey, gi, frameW, opening);
      if (frame <= 0) frame = upvcLegacyLineFramePkrSqft(gi);
      frame *= area;
    }

    const clear = glassTotalV2(estimate, materialType, area) || (windowClearGlassPkrSqft(materialType, wGlass) + windowGlassColorAddonPkrSqft(wGlass)) * area;
    // Sliding mesh is automatic and included without a separate V2 rate.
    const meshRate = opening === "hinged" ? meshZigzagHingedPkrSqft : 0;
    const meshAdd = mesh ? meshRate * area : 0;
    const georgianAdd = materialType === "Aluminum" ? georgianBarTotalV2(estimate) : 0;
    const hardwareAdd = hardwarePkrSqft * area;
    const labourAdd = labourPkrSqft * area;
    if (area <= 0) return baseInstallationFeePkr;
    const brandDiscountRaw = Number(aluminumBrandDiscounts[String(brandKey).trim().toLowerCase()]);
    const brandDiscountPercent = Number.isFinite(brandDiscountRaw)
      ? Math.min(100, Math.max(0, brandDiscountRaw))
      : aluminumFrameDiscountPercent;
    const completeSubtotal = frame + clear + meshAdd + georgianAdd + hardwareAdd + labourAdd;
    const discountedSubtotal = materialType === "Aluminum"
      ? completeSubtotal * (1 - brandDiscountPercent / 100)
      : completeSubtotal;
    return baseInstallationFeePkr + discountedSubtotal;
  }

  return { totalPkrForBrand };
}

/**
 * @param {Record<string, unknown>} pricingMerged — output shape of getMaterialPricing()
 * @param {Record<string, unknown>} bidProjectData — bid_projects document fields
 * @returns {number | null}
 */
export function computeWindowsBudgetPkrFromBidData(pricingMerged, bidProjectData) {
  const data = bidProjectData ?? {};
  const ep = data.estimatePayload;
  if (!ep || typeof ep !== "object") return null;
  const materialType = String(ep.materialType ?? "Aluminum").trim();
  const windowEstimates = Array.isArray(ep.windowEstimates) ? ep.windowEstimates : [];
  if (!windowEstimates.length) return null;

  const brandKey = selectedBrandKeyForWindows(materialType, windowEstimates);
  if (!brandKey) return null;

  const doc = createDocHelpers(pricingMerged);
  let sum = 0;
  for (const est of windowEstimates) {
    if (!est || typeof est !== "object") continue;
    const area = areaSqFt(est);
    sum += doc.totalPkrForBrand(materialType, est, brandKey, area, hasMesh(est));
  }
  if (sum <= 0) return null;
  return Math.round(sum);
}
