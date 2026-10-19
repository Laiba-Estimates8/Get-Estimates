type Data = Record<string, unknown>;
export type PriceChange = {material: string; field: string; oldPrice: number | null; newPrice: number | null};

function amount(value: unknown): number | null {
  if (value == null || value === "") return null;
  const n = Number(value);
  return Number.isFinite(n) ? n : null;
}

function stable(value: unknown): string {
  if (value && typeof value === "object" && !Array.isArray(value)) {
    return JSON.stringify(Object.entries(value).sort(([a], [b]) => a.localeCompare(b)));
  }
  return JSON.stringify(value);
}

/** Compare persisted prices only; ignore timestamps, active flags and row order. */
export function materialPriceChanges(before: Data, after: Data, product = false): PriceChange[] {
  const changes: PriceChange[] = [];
  function compare(material: string, field: string, oldValue: unknown, newValue: unknown) {
    const oldPrice = amount(oldValue);
    const newPrice = amount(newValue);
    if (oldPrice !== newPrice) changes.push({material, field, oldPrice, newPrice});
  }
  if (product) {
    const title = String(after.title || before.title || "Design");
    compare(title, "materialPricePerSqft", before.materialPricePerSqft, after.materialPricePerSqft);
    const oldPillars = (before.materialPricesByPillar || {}) as Data;
    const newPillars = (after.materialPricesByPillar || {}) as Data;
    for (const key of new Set([...Object.keys(oldPillars), ...Object.keys(newPillars)])) {
      compare(`${title} · ${key.replace(/_/g, " ")}`, `materialPricesByPillar.${key}`, oldPillars[key], newPillars[key]);
    }
    return changes;
  }
  const scalars = ["baseInstallationFeePkr", "hardwarePkrSqft", "labourPkrSqft", "meshZigzagHingedPkrSqft", "georgianBarPkrSqft", "aluminumFrameDiscountPercent"];
  const labels: Record<string, string> = {baseInstallationFeePkr: "Installation fee", hardwarePkrSqft: "Window hardware per sq ft", labourPkrSqft: "Window labour per sq ft", meshZigzagHingedPkrSqft: "Hinged Zigzag Fly Mesh per sq ft", georgianBarPkrSqft: "Georgian Bar per sq ft", aluminumFrameDiscountPercent: "Aluminum frame discount"};
  for (const key of scalars) compare(labels[key], key, before[key], after[key]);
  const rowGroups = ["lines", "aluminumSectionPricesV2", "aluminumColorAddonRowsV2", "georgianBarRateRowsV2", "glassRateRowsV2"];
  const priceFields = ["pricePerSqft", "pricePerSft", "pricePerRft", "priceValue"];
  for (const group of rowGroups) {
    const rows = (data: Data) => Array.isArray(data[group]) ? data[group] as Data[] : [];
    const identity = (row: Data) => stable(row.id || Object.fromEntries(["addonId", "designId", "brandId", "formulaType", "panelConfiguration", "requiresUserInput", "glassColor", "temperedStatus", "glassCode", "sectionName", "glazing", "gauge", "operation", "sectionRole", "formulaRule", "brand", "frameColorAddOn", "priceType"].filter((key) => row[key] != null).map((key) => [key, row[key]])));
    const oldRows = new Map(rows(before).map((row) => [identity(row), row]));
    const newRows = new Map(rows(after).map((row) => [identity(row), row]));
    for (const id of new Set([...oldRows.keys(), ...newRows.keys()])) {
      const oldRow = oldRows.get(id) || {};
      const newRow = newRows.get(id) || {};
      const row = {...oldRow, ...newRow};
      const label = [row.label || row.designLabel || row.sectionName || row.frameColorAddOn || row.glassCode || row.id || group, row.brand, row.glazing, row.gauge, row.operation, row.sectionRole, row.formulaRule].filter(Boolean).join(" · ");
      for (const field of priceFields) compare(label, `${group}.${field}`, oldRow[field], newRow[field]);
    }
  }
  // Legacy nested maps remain editable through older clients.
  for (const group of ["aluminumRates", "aluminumColorAddons", "glassPricing", "upvcPricing", "aluminumPanelHandleProfiles", "aluminumBrandDiscounts"]) {
    const walk = (oldValue: unknown, newValue: unknown, path: string) => {
      if ((oldValue && typeof oldValue === "object") || (newValue && typeof newValue === "object")) {
        const oldMap = (oldValue || {}) as Data;
        const newMap = (newValue || {}) as Data;
        for (const key of new Set([...Object.keys(oldMap), ...Object.keys(newMap)])) walk(oldMap[key], newMap[key], `${path}.${key}`);
      } else if (typeof oldValue === "number" || typeof newValue === "number") {
        compare(path.replace(/\./g, " · "), path, oldValue, newValue);
      }
    };
    walk(before[group], after[group], group);
  }
  return changes;
}
