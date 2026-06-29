import { useEffect, useMemo, useState } from "react";
import { getMaterialPricing, saveMaterialPricing } from "../firebase/services";
import {
  BRAND_ROWS,
  defaultAluminumColorAddonRowsV2,
  defaultAluminumSectionPricesV2,
  defaultGlassRateRowsV2,
  findMatchingAluminumSectionRows,
  FORMULA_TYPES,
  OPERATIONS,
  SINGLE_GAUGES,
  DOUBLE_GAUGES,
} from "../firebase/materialPricingV2.js";
import { toFriendlyError } from "../utils/format";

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
        if (!alive) return;
        setLoading(false);
      }
    })();
    return () => {
      alive = false;
    };
  }, []);

  const aluminumSectionPricesV2 = pricing?.aluminumSectionPricesV2 ?? defaultAluminumSectionPricesV2();
  const aluminumColorAddonRowsV2 = pricing?.aluminumColorAddonRowsV2 ?? defaultAluminumColorAddonRowsV2();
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

  const sectionBrand = useMemo(
    () => BRAND_ROWS.find((brand) => brand.id === aluminumBrandId) ?? BRAND_ROWS[0],
    [aluminumBrandId],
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

  function updateSelectedAluminumRow(row, patch) {
    updateArrayRow("aluminumSectionPricesV2", row.__index, patch);
  }

  function updateSelectedAddonRow(row, patch) {
    updateArrayRow("aluminumColorAddonRowsV2", row.__index, patch);
  }

  function updateSelectedGlassRow(row, patch) {
    updateArrayRow("glassRateRowsV2", row.__index, patch);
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
                  subtitle="Mesh is reserved for the next pricing structure and will be wired to its own rows once seeded."
                  badge="Coming next"
                />
                <div className="grid gap-3 rounded-2xl border border-dashed border-[var(--admin-border)] bg-[rgba(255,255,255,0.65)] p-5 text-sm text-[var(--admin-text-muted)]">
                  <p className="m-0">The tab is in place so the admin flow stays consistent.</p>
                  <p className="m-0">We can connect mesh brand, gauge, and panel rules later without changing the page structure again.</p>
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
                  subtitle="This tab is reserved for the next pricing structure. No V2 pricing rows are wired here yet."
                  badge="Coming next"
                />
                <div className="grid gap-3 rounded-2xl border border-dashed border-[var(--admin-border)] bg-[rgba(255,255,255,0.65)] p-5 text-sm text-[var(--admin-text-muted)]">
                  <p className="m-0">We can wire wardrobe panel pricing into this same tab layout when the source rows are ready.</p>
                  <p className="m-0">For now, this view is intentionally read-only and informational.</p>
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
