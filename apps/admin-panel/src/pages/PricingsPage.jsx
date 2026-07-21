import { useEffect, useMemo, useState } from "react";
import { getMaterialPricing, saveMaterialPricing } from "../firebase/services";
import {
  BRAND_ROWS,
  defaultAluminumColorAddonRowsV2,
  defaultAluminumSectionPricesV2,
  defaultGeorgianBarRateRowsV2,
  defaultGlassRateRowsV2,
  findMatchingAluminumSectionRows,
  FORMULA_TYPES,
  mergeMaterialPricingLines,
  OPERATIONS,
  SINGLE_GAUGES,
  DOUBLE_GAUGES,
} from "../firebase/materialPricingV2.js";
import { toFriendlyError } from "../utils/format";
import { adjustNonNegativePrice } from "../utils/priceAdjustment.js";

const ALL = "All";
const ALUMINUM_GLZ = ["Single Glaze", "Double Glaze"];
const GLASS_GLZ = ["Single Glaze", "Double Glaze"];
const TEMPERED_FILTERS = ["All", "Tempered", "Non-Tempered"];
const PRICING_TABS = [
  { id: "aluminum", label: "Aluminum" },
  { id: "upvc", label: "uPVC" },
  { id: "mesh", label: "Mesh" },
  { id: "glass", label: "Glass" },
  { id: "wardrobe", label: "Wardrobe Panels" },
];

const WARDROBE_HANDLE_ROWS = [
  { id: "round_collar", label: "Round Collar", origin: "local" },
  { id: "straight_collar", label: "Straight Collar", origin: "local" },
  { id: "straight_collar_lines", label: "Straight Collar with Lines", origin: "local" },
  { id: "straight_collar_grains", label: "Straight Collar with Grains", origin: "imported" },
];

function clampNonNegNumber(v) {
  const n = Number(v);
  if (!Number.isFinite(n)) return 0;
  return Math.max(0, n);
}

function readFormulaLabel(formulaType, formulaRule) {
  const type = String(formulaType ?? "").trim();
  const rule = String(formulaRule ?? "").trim();
  if (!type) return rule || "Locked";
  const locked = type === FORMULA_TYPES.CUSTOM ? rule || "Custom" : type;
  return rule ? `${rule}` : locked;
}

function SectionTitle({ title, subtitle, badge }) {
  return (
    <div className="flex flex-col gap-2 border-b border-[var(--admin-border-soft)] pb-4">
      <div className="flex flex-wrap items-center gap-3">
        <h3 className="m-0 text-xl font-semibold text-[var(--admin-text)]">{title}</h3>
        {badge ? (
          <span className="rounded-full border border-[var(--admin-border)] bg-[var(--admin-accent-soft)] px-3 py-1 text-xs font-semibold text-[var(--admin-accent-strong)]">
            {badge}
          </span>
        ) : null}
      </div>
      <p className="m-0 max-w-4xl text-sm text-[var(--admin-text-muted)]">{subtitle}</p>
    </div>
  );
}

function RowCheckbox({ checked, onChange, disabled }) {
  return (
    <input
      className="h-4 w-4 rounded border-[var(--admin-border)] text-[var(--admin-accent)] focus:ring-[var(--admin-accent)]"
      type="checkbox"
      checked={checked}
      onChange={onChange}
      disabled={disabled}
    />
  );
}

function PricingTabButton({ active, children, ...props }) {
  return (
    <button
      type="button"
      className={`pricing-v2-tab ${active ? "pricing-v2-tab-active" : ""}`}
      aria-pressed={active}
      {...props}
    >
      {children}
    </button>
  );
}

function PriceAdjustmentControls({ scopeLabel, rowCount, disabled, onApply }) {
  const [direction, setDirection] = useState("increase");
  const [mode, setMode] = useState("percentage");
  const [amount, setAmount] = useState("");
  const [validationError, setValidationError] = useState("");

  function applyAdjustment() {
    const parsedAmount = Number(String(amount).trim());
    if (!Number.isFinite(parsedAmount) || parsedAmount <= 0) {
      setValidationError("Enter a value greater than zero.");
      return;
    }
    onApply({ direction, mode, amount: parsedAmount });
    setAmount("");
    setValidationError("");
  }

  return (
    <div className="grid gap-3 border-y border-[var(--admin-border-soft)] bg-[var(--admin-bg-deep)]/55 px-4 py-4 md:grid-cols-[minmax(140px,0.8fr)_minmax(160px,1fr)_minmax(150px,1fr)_auto] md:items-end">
      <label className="grid gap-1">
        <span className="text-sm font-medium text-[var(--admin-text-muted)]">Adjustment</span>
        <select value={direction} onChange={(e) => setDirection(e.target.value)} disabled={disabled}>
          <option value="increase">Increase (+)</option>
          <option value="decrease">Decrease (-)</option>
        </select>
      </label>
      <label className="grid gap-1">
        <span className="text-sm font-medium text-[var(--admin-text-muted)]">Adjustment type</span>
        <select value={mode} onChange={(e) => setMode(e.target.value)} disabled={disabled}>
          <option value="percentage">Percentage (%)</option>
          <option value="fixed">Fixed amount (PKR)</option>
        </select>
      </label>
      <label className="grid gap-1">
        <span className="text-sm font-medium text-[var(--admin-text-muted)]">
          {mode === "percentage" ? "Percentage" : "Amount (PKR)"}
        </span>
        <input
          className="input"
          type="number"
          min="0"
          step="any"
          inputMode="decimal"
          value={amount}
          onChange={(e) => setAmount(e.target.value)}
          placeholder={mode === "percentage" ? "e.g. 5" : "e.g. 100"}
          disabled={disabled}
        />
        {validationError ? <span className="text-xs font-medium text-red-600">{validationError}</span> : null}
      </label>
      <button
        type="button"
        className="btn btn-outline min-h-[42px] whitespace-nowrap"
        onClick={applyAdjustment}
        disabled={disabled || rowCount === 0}
      >
        Apply to {scopeLabel} ({rowCount})
      </button>
    </div>
  );
}

function PricingsPage() {
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");
  const [pricing, setPricing] = useState(null);
  const [activeTab, setActiveTab] = useState("aluminum");

  const [aluminumBrandId, setAluminumBrandId] = useState("chawla");
  const [aluminumGlazing, setAluminumGlazing] = useState("Single Glaze");
  const [aluminumGauge, setAluminumGauge] = useState("0.9mm");
  const [aluminumOperation, setAluminumOperation] = useState("Sliding");
  const [addonBrandId, setAddonBrandId] = useState("chawla");
  const [georgianBrandId, setGeorgianBrandId] = useState("chawla");
  const [glassGlazingFilter, setGlassGlazingFilter] = useState(ALL);
  const [glassTemperedFilter, setGlassTemperedFilter] = useState(ALL);

  useEffect(() => {
    let alive = true;
    (async () => {
      try {
        setLoading(true);
        setError("");
        const data = await getMaterialPricing();
        if (!alive) return;
        setPricing(data);
      } catch (e) {
        if (!alive) return;
        setError(toFriendlyError(e, "Failed to load pricing."));
      } finally {
        if (alive) setLoading(false);
      }
    })();
    return () => {
      alive = false;
    };
  }, []);

  const aluminumSectionPricesV2 = pricing?.aluminumSectionPricesV2 ?? defaultAluminumSectionPricesV2();
  const aluminumColorAddonRowsV2 = pricing?.aluminumColorAddonRowsV2 ?? defaultAluminumColorAddonRowsV2();
  const georgianBarRateRowsV2 = pricing?.georgianBarRateRowsV2 ?? defaultGeorgianBarRateRowsV2();
  const glassRateRowsV2 = pricing?.glassRateRowsV2 ?? defaultGlassRateRowsV2();

  const activeAluminumRows = useMemo(() => {
    return aluminumSectionPricesV2
      .map((row, index) => ({ ...row, __index: index }))
      .filter((row) => {
        if (String(row.brandId ?? "") !== aluminumBrandId) return false;
        if (String(row.glazing ?? "") !== aluminumGlazing) return false;
        if (String(row.gauge ?? "") !== aluminumGauge) return false;
        if (String(row.operation ?? "") !== aluminumOperation) return false;
        return true;
      });
  }, [aluminumSectionPricesV2, aluminumBrandId, aluminumGlazing, aluminumGauge, aluminumOperation]);

  const activeAddonRows = useMemo(() => {
    return aluminumColorAddonRowsV2
      .map((row, index) => ({ ...row, __index: index }))
      .filter((row) => String(row.brandId ?? "") === addonBrandId);
  }, [aluminumColorAddonRowsV2, addonBrandId]);

  const activeGlassRows = useMemo(() => {
    return glassRateRowsV2
      .map((row, index) => ({ ...row, __index: index }))
      .filter((row) => {
        if (glassGlazingFilter !== ALL && String(row.glazing ?? "") !== glassGlazingFilter) return false;
        if (glassTemperedFilter !== ALL && String(row.temperedStatus ?? "") !== glassTemperedFilter) return false;
        return true;
      });
  }, [glassRateRowsV2, glassGlazingFilter, glassTemperedFilter]);

  const activeGeorgianRows = useMemo(() => {
    return georgianBarRateRowsV2
      .map((row, index) => ({ ...row, __index: index }))
      .filter((row) => String(row.brandId ?? "") === georgianBrandId);
  }, [georgianBarRateRowsV2, georgianBrandId]);

  const sectionBrand = useMemo(
    () => BRAND_ROWS.find((brand) => brand.id === aluminumBrandId) ?? BRAND_ROWS[0],
    [aluminumBrandId],
  );

  const sectionBrandRowCount = useMemo(
    () => aluminumSectionPricesV2.filter((row) => String(row.brandId ?? "") === aluminumBrandId).length,
    [aluminumSectionPricesV2, aluminumBrandId],
  );

  const addonBrand = useMemo(
    () => BRAND_ROWS.find((brand) => brand.id === addonBrandId) ?? BRAND_ROWS[0],
    [addonBrandId],
  );

  const selectedAluminumBaseRows = useMemo(
    () =>
      findMatchingAluminumSectionRows(aluminumSectionPricesV2, {
        brandId: aluminumBrandId,
        glazing: aluminumGlazing,
        gauge: aluminumGauge,
        operation: aluminumOperation,
      }),
    [aluminumSectionPricesV2, aluminumBrandId, aluminumGlazing, aluminumGauge, aluminumOperation],
  );

  useEffect(() => {
    const allowed = String(aluminumGlazing).startsWith("Double") ? DOUBLE_GAUGES : SINGLE_GAUGES;
    if (!allowed.includes(aluminumGauge)) {
      setAluminumGauge(allowed[0]);
    }
  }, [aluminumGlazing, aluminumGauge]);

  function updateArrayRow(listKey, rowIndex, patch) {
    setPricing((prev) => {
      if (!prev) return prev;
      const rows = Array.isArray(prev[listKey]) ? [...prev[listKey]] : [];
      const current = rows[rowIndex] && typeof rows[rowIndex] === "object" ? { ...rows[rowIndex] } : {};
      rows[rowIndex] = { ...current, ...patch };
      return { ...prev, [listKey]: rows };
    });
  }

  function updateScalar(key, value) {
    setPricing((prev) => (prev ? { ...prev, [key]: clampNonNegNumber(value) } : prev));
  }

  function updatePricingLine(lineId, value) {
    setPricing((prev) => {
      if (!prev) return prev;
      const lines = mergeMaterialPricingLines(prev.lines);
      return {
        ...prev,
        lines: lines.map((line) =>
          line.id === lineId ? { ...line, pricePerSqft: clampNonNegNumber(value) } : line,
        ),
      };
    });
  }

  function updateWardrobeHandleRate(profileId, origin, value) {
    setPricing((prev) => {
      if (!prev) return prev;
      const profiles = { ...(prev.aluminumPanelHandleProfiles ?? {}) };
      profiles[profileId] = {
        ...(profiles[profileId] ?? {}),
        [origin]: clampNonNegNumber(value),
      };
      return { ...prev, aluminumPanelHandleProfiles: profiles };
    });
  }

  function updateSelectedAluminumRow(row, patch) {
    updateArrayRow("aluminumSectionPricesV2", row.__index, patch);
  }

  function updateSelectedAddonRow(row, patch) {
    updateArrayRow("aluminumColorAddonRowsV2", row.__index, patch);
  }

  function updateSelectedGlassRow(row, patch) {
    updateArrayRow("glassRateRowsV2", row.__index, patch);
  }

  function updateSelectedGeorgianRow(row, patch) {
    updateArrayRow("georgianBarRateRowsV2", row.__index, patch);
  }

  function applyRowsAdjustment({ listKey, defaultRows, matches, priceField, fallbackField, scopeLabel }, adjustment) {
    setPricing((prev) => {
      if (!prev) return prev;
      const rows = Array.isArray(prev[listKey]) ? prev[listKey] : defaultRows();
      return {
        ...prev,
        [listKey]: rows.map((row, index) => {
          if (!matches(row, index)) return row;
          const currentPrice = row[priceField] ?? row[fallbackField] ?? 0;
          return {
            ...row,
            [priceField]: adjustNonNegativePrice(
              currentPrice,
              adjustment.direction,
              adjustment.mode,
              adjustment.amount,
            ),
          };
        }),
      };
    });

    const directionLabel = adjustment.direction === "decrease" ? "Decreased" : "Increased";
    const amountLabel = adjustment.mode === "percentage"
      ? `${adjustment.amount}%`
      : `PKR ${adjustment.amount.toLocaleString()}`;
    setError("");
    setMessage(
      `${directionLabel} ${scopeLabel} prices by ${amountLabel}. Review the values, then select Save Changes.`,
    );
  }

  async function onSave() {
    if (!pricing) return;
    try {
      setSaving(true);
      setError("");
      setMessage("");
      await saveMaterialPricing(pricing);
      const reloaded = await getMaterialPricing();
      setPricing(reloaded);
      setMessage("Saved and synced.");
    } catch (e) {
      setError(toFriendlyError(e, "Failed to save pricing."));
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="pricing-v2-page flex flex-col gap-6 pb-6">
      <header className="pricing-v2-hero card flex flex-col gap-6">
        <div className="pricing-v2-heading">
          <p className="pricing-v2-eyebrow">Admin Pricing V2</p>
          <h2 className="pricing-v2-title">Prices of Material V2</h2>
          <p className="pricing-v2-subtitle">Previous model: Prices of Material</p>
        </div>

        <div className="pricing-v2-headerbar">
          <div className="pricing-v2-tabs" role="tablist" aria-label="Pricing module sections">
            {PRICING_TABS.map((tab) => (
              <PricingTabButton
                key={tab.id}
                active={activeTab === tab.id}
                onClick={() => setActiveTab(tab.id)}
                aria-selected={activeTab === tab.id}
                role="tab"
              >
                {tab.label}
              </PricingTabButton>
            ))}
          </div>
          <button className="btn btn-accent" type="button" onClick={onSave} disabled={saving || loading || !pricing}>
            {saving ? "Saving..." : "Save Changes"}
          </button>
        </div>
      </header>

      {message ? <div className="alert alert-success" role="status">{message}</div> : null}
      {error ? <div className="alert alert-danger" role="alert">{error}</div> : null}

      {loading ? (
        <div className="card">
          <div className="muted">Loading pricing...</div>
        </div>
      ) : null}

      {pricing && !loading ? (
        <>
          <section className="pricing-v2-panel">
            {activeTab === "aluminum" ? (
              <div className="pricing-v2-aluminum-stack">
                <section className="pricing-v2-section card flex flex-col gap-4">
                  <SectionTitle
                    title="Aluminum Section Prices"
                    subtitle="Only Price/RFT and Active are editable. Brand, glazing, gauge, operation, section metadata, and formula rule are locked."
                    badge={`${sectionBrand.label} · ${selectedAluminumBaseRows.length} matched rows`}
                  />

                  <div className="pricing-v2-controls grid gap-3 md:grid-cols-4">
                    <label className="grid gap-1">
                      <span className="text-sm font-medium text-[var(--admin-text-muted)]">Brand</span>
                      <select value={aluminumBrandId} onChange={(e) => setAluminumBrandId(e.target.value)} disabled={saving}>
                        {BRAND_ROWS.map((brand) => (
                          <option key={brand.id} value={brand.id}>{brand.label}</option>
                        ))}
                      </select>
                    </label>
                    <label className="grid gap-1">
                      <span className="text-sm font-medium text-[var(--admin-text-muted)]">Glazing</span>
                      <select value={aluminumGlazing} onChange={(e) => setAluminumGlazing(e.target.value)} disabled={saving}>
                        {ALUMINUM_GLZ.map((item) => <option key={item} value={item}>{item}</option>)}
                      </select>
                    </label>
                    <label className="grid gap-1">
                      <span className="text-sm font-medium text-[var(--admin-text-muted)]">Gauge</span>
                      <select value={aluminumGauge} onChange={(e) => setAluminumGauge(e.target.value)} disabled={saving}>
                        {(String(aluminumGlazing).startsWith("Double") ? DOUBLE_GAUGES : SINGLE_GAUGES).map((item) => (
                          <option key={item} value={item}>{item}</option>
                        ))}
                      </select>
                    </label>
                    <label className="grid gap-1">
                      <span className="text-sm font-medium text-[var(--admin-text-muted)]">Operation</span>
                      <select value={aluminumOperation} onChange={(e) => setAluminumOperation(e.target.value)} disabled={saving}>
                        {OPERATIONS.map((item) => <option key={item} value={item}>{item}</option>)}
                      </select>
                    </label>
                  </div>

                  <PriceAdjustmentControls
                    scopeLabel={sectionBrand.label}
                    rowCount={sectionBrandRowCount}
                    disabled={saving}
                    onApply={(adjustment) =>
                      applyRowsAdjustment(
                        {
                          listKey: "aluminumSectionPricesV2",
                          defaultRows: defaultAluminumSectionPricesV2,
                          matches: (row) => String(row.brandId ?? "") === aluminumBrandId,
                          priceField: "pricePerRft",
                          fallbackField: "sourcePricePerRft",
                          scopeLabel: sectionBrand.label,
                        },
                        adjustment,
                      )
                    }
                  />

                  <div className="pricing-v2-table-shell">
                    <table className="table">
                      <thead>
                        <tr>
                          <th>Brand</th>
                          <th>Glazing</th>
                          <th>Gauge</th>
                          <th>Operation</th>
                          <th>Section Name</th>
                          <th>Section Role</th>
                          <th>Formula Rule</th>
                          <th>Price/RFT</th>
                          <th>Active</th>
                        </tr>
                      </thead>
                      <tbody>
                        {activeAluminumRows.map((row) => (
                          <tr key={`${row.brandId}-${row.sectionName}-${row.formulaRule}-${row.__index}`}>
                            <td>{row.brand}</td>
                            <td>{row.glazing}</td>
                            <td>{row.gauge}</td>
                            <td>{row.operation}</td>
                            <td>{row.sectionName}</td>
                            <td>{row.sectionRole}</td>
                            <td>
                              <div className="grid gap-1">
                                <span className="font-medium text-[var(--admin-text)]">{readFormulaLabel(row.formulaType, row.formulaRule)}</span>
                                <span className="text-xs text-[var(--admin-text-muted)]">{String(row.formulaType ?? "").trim() || "Locked"}</span>
                              </div>
                            </td>
                            <td style={{ minWidth: 140 }}>
                              <input
                                className="input"
                                type="number"
                                inputMode="decimal"
                                value={String(row.pricePerRft ?? row.sourcePricePerRft ?? 0)}
                                onChange={(e) => updateSelectedAluminumRow(row, { pricePerRft: clampNonNegNumber(e.target.value) })}
                                disabled={saving}
                              />
                            </td>
                            <td>
                              <RowCheckbox
                                checked={Boolean(row.active)}
                                onChange={(e) => updateSelectedAluminumRow(row, { active: e.target.checked })}
                                disabled={saving}
                              />
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </section>

                <section className="pricing-v2-section card flex flex-col gap-4">
                  <SectionTitle
                    title="Aluminum Color Add-ons"
                    subtitle="Price Type is locked. Admin can only edit Price Value and Active."
                    badge={`${addonBrand.label} · ${activeAddonRows.length} rows`}
                  />

                  <div className="pricing-v2-controls grid gap-3 md:grid-cols-4">
                    <label className="grid gap-1">
                      <span className="text-sm font-medium text-[var(--admin-text-muted)]">Brand</span>
                      <select value={addonBrandId} onChange={(e) => setAddonBrandId(e.target.value)} disabled={saving}>
                        {BRAND_ROWS.map((brand) => (
                          <option key={brand.id} value={brand.id}>{brand.label}</option>
                        ))}
                      </select>
                    </label>
                  </div>

                  <PriceAdjustmentControls
                    scopeLabel={addonBrand.label}
                    rowCount={activeAddonRows.length}
                    disabled={saving}
                    onApply={(adjustment) =>
                      applyRowsAdjustment(
                        {
                          listKey: "aluminumColorAddonRowsV2",
                          defaultRows: defaultAluminumColorAddonRowsV2,
                          matches: (row) => String(row.brandId ?? "") === addonBrandId,
                          priceField: "priceValue",
                          fallbackField: "sourcePriceValue",
                          scopeLabel: `${addonBrand.label} color add-on`,
                        },
                        adjustment,
                      )
                    }
                  />

                  <div className="pricing-v2-table-shell">
                    <table className="table">
                      <thead>
                        <tr>
                          <th>Brand</th>
                          <th>Frame Color/Add-on</th>
                          <th>Price Type</th>
                          <th>Price Value</th>
                          <th>Active</th>
                        </tr>
                      </thead>
                      <tbody>
                        {activeAddonRows.map((row) => (
                          <tr key={`${row.brandId}-${row.addonId}-${row.__index}`}>
                            <td>{row.brand}</td>
                            <td>{row.frameColorAddOn}</td>
                            <td>
                              <div className="grid gap-1">
                                <span className="font-medium">{row.priceType}</span>
                                <span className="text-xs text-[var(--admin-text-muted)]">Locked</span>
                              </div>
                            </td>
                            <td style={{ minWidth: 140 }}>
                              <input
                                className="input"
                                type="number"
                                inputMode="decimal"
                                value={String(row.priceValue ?? row.sourcePriceValue ?? 0)}
                                onChange={(e) => updateSelectedAddonRow(row, { priceValue: clampNonNegNumber(e.target.value) })}
                                disabled={saving}
                              />
                            </td>
                            <td>
                              <RowCheckbox
                                checked={Boolean(row.active)}
                                onChange={(e) => updateSelectedAddonRow(row, { active: e.target.checked })}
                                disabled={saving}
                              />
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </section>

                <section className="pricing-v2-section card flex flex-col gap-4">
                  <SectionTitle
                    title="Georgian Bar Designs"
                    subtitle="Each design is priced per running foot using its locked vertical and horizontal bar formula."
                    badge={`${activeGeorgianRows.length} designs`}
                  />

                  <div className="pricing-v2-controls grid gap-3 md:grid-cols-4">
                    <label className="grid gap-1">
                      <span className="text-sm font-medium text-[var(--admin-text-muted)]">Brand</span>
                      <select value={georgianBrandId} onChange={(e) => setGeorgianBrandId(e.target.value)} disabled={saving}>
                        {BRAND_ROWS.map((brand) => (
                          <option key={brand.id} value={brand.id}>{brand.label}</option>
                        ))}
                      </select>
                    </label>
                  </div>

                  <PriceAdjustmentControls
                    scopeLabel={BRAND_ROWS.find((brand) => brand.id === georgianBrandId)?.label ?? "brand"}
                    rowCount={activeGeorgianRows.length}
                    disabled={saving}
                    onApply={(adjustment) =>
                      applyRowsAdjustment(
                        {
                          listKey: "georgianBarRateRowsV2",
                          defaultRows: defaultGeorgianBarRateRowsV2,
                          matches: (row) => String(row.brandId ?? "") === georgianBrandId,
                          priceField: "pricePerRft",
                          fallbackField: "sourcePricePerRft",
                          scopeLabel: `${BRAND_ROWS.find((brand) => brand.id === georgianBrandId)?.label ?? "brand"} Georgian design`,
                        },
                        adjustment,
                      )
                    }
                  />

                  <div className="pricing-v2-table-shell">
                    <table className="table">
                      <thead>
                        <tr>
                          <th>Brand</th>
                          <th>Design</th>
                          <th>Formula</th>
                          <th>Price/RFT</th>
                          <th>Active</th>
                        </tr>
                      </thead>
                      <tbody>
                        {activeGeorgianRows.map((row) => (
                          <tr key={`${row.brandId}-${row.designId}-${row.__index}`}>
                            <td>{row.brand}</td>
                            <td>{row.designLabel}</td>
                            <td>
                              <div className="grid gap-1">
                                <span className="font-medium">{row.formulaRule}</span>
                                <span className="text-xs text-[var(--admin-text-muted)]">Locked</span>
                              </div>
                            </td>
                            <td style={{ minWidth: 140 }}>
                              <input
                                className="input"
                                type="number"
                                inputMode="decimal"
                                value={String(row.pricePerRft ?? row.sourcePricePerRft ?? 0)}
                                onChange={(e) => updateSelectedGeorgianRow(row, { pricePerRft: clampNonNegNumber(e.target.value) })}
                                disabled={saving}
                              />
                            </td>
                            <td>
                              <RowCheckbox
                                checked={Boolean(row.active)}
                                onChange={(e) => updateSelectedGeorgianRow(row, { active: e.target.checked })}
                                disabled={saving}
                              />
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </section>
              </div>
            ) : null}

            {activeTab === "upvc" ? (
              <section className="pricing-v2-section card flex flex-col gap-4">
                <SectionTitle
                  title="uPVC Pricing"
                  subtitle="uPVC remains on the legacy calculation path and does not use Pricing V2 rows."
                  badge="Legacy path"
                />
                <div className="grid gap-3 rounded-2xl border border-dashed border-[var(--admin-border)] bg-[rgba(255,255,255,0.65)] p-5 text-sm text-[var(--admin-text-muted)]">
                  <p className="m-0">No V2 edit fields are exposed here.</p>
                  <p className="m-0">The existing uPVC pricing logic continues to run unchanged in backend and app calculations.</p>
                </div>
              </section>
            ) : null}

            {activeTab === "mesh" ? (
              <section className="pricing-v2-section card flex flex-col gap-4">
                <SectionTitle
                  title="Mesh Pricing"
                  subtitle="Sliding windows use standard mesh; Open Hinged windows use Zigzag Fly Mesh. Rates are applied per square foot."
                  badge="2 active rates"
                />
                <div className="grid gap-4 md:grid-cols-2">
                  <label className="grid gap-2 rounded-2xl border border-[var(--admin-border)] bg-[rgba(255,255,255,0.65)] p-5">
                    <span className="font-semibold text-[var(--admin-text)]">Sliding Window Mesh</span>
                    <span className="text-sm text-[var(--admin-text-muted)]">Price per square foot (PKR)</span>
                    <input
                      className="input"
                      type="number"
                      min="0"
                      inputMode="decimal"
                      value={String(pricing.meshSlidingPkrSqft ?? pricing.meshZigzagHingedPkrSqft ?? 750)}
                      onChange={(e) => updateScalar("meshSlidingPkrSqft", e.target.value)}
                      disabled={saving}
                    />
                  </label>
                  <label className="grid gap-2 rounded-2xl border border-[var(--admin-border)] bg-[rgba(255,255,255,0.65)] p-5">
                    <span className="font-semibold text-[var(--admin-text)]">Open Hinged Zigzag Fly Mesh</span>
                    <span className="text-sm text-[var(--admin-text-muted)]">Price per square foot (PKR)</span>
                    <input
                      className="input"
                      type="number"
                      min="0"
                      inputMode="decimal"
                      value={String(pricing.meshZigzagHingedPkrSqft ?? 750)}
                      onChange={(e) => updateScalar("meshZigzagHingedPkrSqft", e.target.value)}
                      disabled={saving}
                    />
                  </label>
                </div>
              </section>
            ) : null}

            {activeTab === "glass" ? (
              <section className="pricing-v2-section card flex flex-col gap-4">
                <SectionTitle
                  title="Glass Rates"
                  subtitle="GlassCode is the lookup key. Admin can edit only Price/SFT and Active."
                  badge={`${activeGlassRows.length} rows visible`}
                />

                <div className="pricing-v2-controls grid gap-3 md:grid-cols-4">
                  <label className="grid gap-1">
                    <span className="text-sm font-medium text-[var(--admin-text-muted)]">Glazing</span>
                    <select value={glassGlazingFilter} onChange={(e) => setGlassGlazingFilter(e.target.value)} disabled={saving}>
                      <option value={ALL}>All</option>
                      {GLASS_GLZ.map((item) => <option key={item} value={item}>{item}</option>)}
                    </select>
                  </label>
                  <label className="grid gap-1">
                    <span className="text-sm font-medium text-[var(--admin-text-muted)]">Tempered Status</span>
                    <select value={glassTemperedFilter} onChange={(e) => setGlassTemperedFilter(e.target.value)} disabled={saving}>
                      {TEMPERED_FILTERS.map((item) => <option key={item} value={item}>{item}</option>)}
                    </select>
                  </label>
                </div>

                <PriceAdjustmentControls
                  scopeLabel="filtered glass rows"
                  rowCount={activeGlassRows.length}
                  disabled={saving}
                  onApply={(adjustment) => {
                    const visibleIndexes = new Set(activeGlassRows.map((row) => row.__index));
                    applyRowsAdjustment(
                      {
                        listKey: "glassRateRowsV2",
                        defaultRows: defaultGlassRateRowsV2,
                        matches: (_row, index) => visibleIndexes.has(index),
                        priceField: "pricePerSft",
                        fallbackField: "sourcePricePerSft",
                        scopeLabel: "filtered glass",
                      },
                      adjustment,
                    );
                  }}
                />

                <div className="pricing-v2-table-shell">
                  <table className="table">
                    <thead>
                      <tr>
                        <th>Glass Code</th>
                        <th>Glazing</th>
                        <th>Tempered Status</th>
                        <th>Gauge</th>
                        <th>Glass Color</th>
                        <th>Price/SFT</th>
                        <th>Active</th>
                      </tr>
                    </thead>
                    <tbody>
                      {activeGlassRows.map((row) => (
                        <tr key={`${row.glassCode}-${row.__index}`}>
                          <td>
                            <div className="grid gap-1">
                              <span className="font-medium">{row.glassCode}</span>
                              <span className="text-xs text-[var(--admin-text-muted)]">{row.colorGroup}</span>
                            </div>
                          </td>
                          <td>{row.glazing}</td>
                          <td>{row.temperedStatus}</td>
                          <td>{row.gauge}</td>
                          <td>{row.glassColor}</td>
                          <td style={{ minWidth: 140 }}>
                            <input
                              className="input"
                              type="number"
                              inputMode="decimal"
                              value={String(row.pricePerSft ?? row.sourcePricePerSft ?? 0)}
                              onChange={(e) => updateSelectedGlassRow(row, { pricePerSft: clampNonNegNumber(e.target.value) })}
                              disabled={saving}
                            />
                          </td>
                          <td>
                            <RowCheckbox
                              checked={Boolean(row.active)}
                              onChange={(e) => updateSelectedGlassRow(row, { active: e.target.checked })}
                              disabled={saving}
                            />
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              </section>
            ) : null}

            {activeTab === "wardrobe" ? (
              <section className="pricing-v2-section card flex flex-col gap-4">
                <SectionTitle
                  title="Wardrobe Panels"
                  subtitle="The Homeowner estimate adds the panel base, selected handle profile, glass, tint, and imported finish rates."
                  badge="Live estimate inputs"
                />
                <div className="grid gap-4 md:grid-cols-2">
                  <label className="grid gap-2 rounded-2xl border border-[var(--admin-border)] bg-[rgba(255,255,255,0.65)] p-5">
                    <span className="font-semibold text-[var(--admin-text)]">Aluminum Panel Base</span>
                    <span className="text-sm text-[var(--admin-text-muted)]">Price per square foot (PKR)</span>
                    <input
                      className="input"
                      type="number"
                      min="0"
                      inputMode="decimal"
                      value={String(mergeMaterialPricingLines(pricing.lines).find((line) => line.id === "wardrobe_panels.aluminum")?.pricePerSqft ?? 0)}
                      onChange={(e) => updatePricingLine("wardrobe_panels.aluminum", e.target.value)}
                      disabled={saving}
                    />
                  </label>
                  {WARDROBE_HANDLE_ROWS.map((row) => (
                    <label key={row.id} className="grid gap-2 rounded-2xl border border-[var(--admin-border)] bg-[rgba(255,255,255,0.65)] p-5">
                      <span className="font-semibold text-[var(--admin-text)]">{row.label}</span>
                      <span className="text-sm text-[var(--admin-text-muted)]">{row.origin === "imported" ? "Imported" : "Local"} add-on per square foot (PKR)</span>
                      <input
                        className="input"
                        type="number"
                        min="0"
                        inputMode="decimal"
                        value={String(pricing.aluminumPanelHandleProfiles?.[row.id]?.[row.origin] ?? 0)}
                        onChange={(e) => updateWardrobeHandleRate(row.id, row.origin, e.target.value)}
                        disabled={saving}
                      />
                    </label>
                  ))}
                </div>
              </section>
            ) : null}

          </section>

          <section className="pricing-v2-section card flex flex-col gap-3">
            <SectionTitle
              title="Release Notes"
              subtitle="The backend applies formulas during estimate and budget calculation. This page is price-only by design."
            />
            <div className="grid gap-2 text-sm text-[var(--admin-text-muted)]">
              <p className="m-0">Formula Rule values remain locked from the V2 seed logic.</p>
              <p className="m-0">Manual rows are still editable as prices, but the backend excludes them from automatic totals.</p>
              <p className="m-0">uPVC remains unchanged and continues to use the legacy path.</p>
            </div>
          </section>
        </>
      ) : null}
    </div>
  );
}

export default PricingsPage;
