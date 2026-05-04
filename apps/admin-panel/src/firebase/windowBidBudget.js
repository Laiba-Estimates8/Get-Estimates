/**
 * Recomputes windows marketplace "budget" PKR from bid_projects.estimatePayload
 * using the same rules as the homeowner app (WindowEstimateMaterialPricing + MaterialPricingDoc).
 * Used when Firestore still has the legacy placeholder estimatedAmountByApp (85000).
 */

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
  const list = thick === "8mm" ? GLASS_8MM : []; // simplified: 6mm uses kAluminumGlassColors in app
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

function normalizeGlassColorId(raw) {
  const s = String(raw ?? "")
    .trim()
    .toLowerCase();
  if (!s || s === "clear") return "clear";
  const mercury = {
    "mercury brown": "mercury_brown",
    "mercury green": "mercury_green",
    "mercury blue": "mercury_blue",
    "mercury grey": "mercury_grey",
  };
  if (mercury[s]) return mercury[s];
  if (s === "black") return "black";
  if (["brown", "green", "blue", "grey"].includes(s)) return s;
  return "clear";
}

function createDocHelpers(merged) {
  const baseInstallationFeePkr = Number(merged.baseInstallationFeePkr ?? 0) || 0;
  const meshZigzagHingedPkrSqft = Number(merged.meshZigzagHingedPkrSqft ?? 750) || 0;
  const glassPricing = merged.glassPricing && typeof merged.glassPricing === "object" ? merged.glassPricing : {};
  const aluminumRates =
    merged.aluminumRates && typeof merged.aluminumRates === "object" ? merged.aluminumRates : {};
  const aluminumColorAddons =
    merged.aluminumColorAddons && typeof merged.aluminumColorAddons === "object"
      ? merged.aluminumColorAddons
      : {};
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
      frame += aluminumWindowFramePkrSqft(brandKey, gi, gauge);
      frame += aluminumFinishAddonPkrSqft(frameColorLabel(estimate, materialType), gi);
    } else {
      frame = upvcWindowFramePkrSqft(brandKey, gi, frameW, opening);
      if (frame <= 0) frame = upvcLegacyLineFramePkrSqft(gi);
    }

    const clear = windowClearGlassPkrSqft(materialType, wGlass);
    const tint = windowGlassColorAddonPkrSqft(wGlass);
    const meshAdd = mesh ? meshZigzagHingedPkrSqft : 0;
    const ratePerSqFt = frame + clear + tint + meshAdd;
    if (area <= 0) return baseInstallationFeePkr;
    return baseInstallationFeePkr + ratePerSqFt * area;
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
