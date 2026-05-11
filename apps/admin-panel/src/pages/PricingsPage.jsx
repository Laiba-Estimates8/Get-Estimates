import { useEffect, useMemo, useState } from "react";
import { getMaterialPricing, saveMaterialPricing } from "../firebase/services";
import { toFriendlyError } from "../utils/format";

function clampNonNegNumber(v) {
  const n = Number(v);
  if (!Number.isFinite(n)) return 0;
  return Math.max(0, n);
}

function mapDeepNumericValues(node, mapper) {
  if (typeof node === "number" && Number.isFinite(node)) return mapper(node);
  if (Array.isArray(node)) return node.map((x) => mapDeepNumericValues(x, mapper));
  if (node && typeof node === "object") {
    const out = {};
    Object.entries(node).forEach(([k, v]) => {
      out[k] = mapDeepNumericValues(v, mapper);
    });
    return out;
  }
  return node;
}

function PricingsPage() {
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [message, setMessage] = useState("");

  const [pricing, setPricing] = useState(null);

  const [bulkDirection, setBulkDirection] = useState("+");
  const [bulkMode, setBulkMode] = useState("fixed");
  const [bulkValue, setBulkValue] = useState("");

  const [section, setSection] = useState("windows_aluminum");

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

  const aluminumRates = pricing?.aluminumRates ?? {};
  const aluminumColorAddons = pricing?.aluminumColorAddons ?? {};
  const upvcPricing = pricing?.upvcPricing ?? {};
  const glassPricing = pricing?.glassPricing ?? {};
  const meshZigzagHingedPkrSqft = pricing?.meshZigzagHingedPkrSqft ?? 0;
  const aluminumPanelHandleProfiles = pricing?.aluminumPanelHandleProfiles ?? {};

  const aluminumBrandLabel = (brandId) => {
    const id = String(brandId ?? "");
    const map = {
      chawla: "Chawla",
      prime: "Prime",
      pak_alco: "PAK - Alco",
      alcon: "Alcon",
      metallife: "Metallife",
      metallex: "Metallex",
      premium: "Premium",
      pak_altech: "PAK - Altech",
    };
    return map[id] ?? id.replaceAll("_", " ");
  };

  const glazingLabel = (gk) => (gk === "double" ? "Double Glaze" : "Single Glaze");

  function setPricingAtPath(path, rawVal) {
    setPricing((prev) => {
      if (!prev) return prev;
      const parts = String(path).split(".").filter(Boolean);
      const nextRoot = { ...prev };
      let cursor = nextRoot;
      for (let i = 0; i < parts.length - 1; i++) {
        const k = parts[i];
        const v = cursor[k];
        cursor[k] = v && typeof v === "object" && !Array.isArray(v) ? { ...v } : {};
        cursor = cursor[k];
      }
      cursor[parts[parts.length - 1]] = clampNonNegNumber(rawVal);
      return nextRoot;
    });
  }

  function applyBulkAdjustment() {
    if (!pricing) return;
    const raw = Number(bulkValue);
    if (!Number.isFinite(raw) || raw <= 0) {
      setError("Enter a valid bulk adjustment value.");
      return;
    }
    const dir = bulkDirection === "-" ? -1 : 1;
    const isPct = bulkMode === "percent";
    if (isPct && raw > 100 && dir === -1) {
      setError("Percentage decrease cannot exceed 100%.");
      return;
    }

    const adj = (v) => {
      const base = Number(v) || 0;
      const delta = isPct ? (base * raw) / 100 : raw;
      const next = base + dir * delta;
      return Math.max(0, Math.round(next));
    };

    setError("");
    setMessage("");
    setPricing((prev) => {
      if (!prev) return prev;
      return mapDeepNumericValues(prev, adj);
    });
    setMessage(
      `Applied ${bulkDirection === "+" ? "increase" : "decrease"} of ${raw}${isPct ? "%" : ""} to all rates.`,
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
      setError(toFriendlyError(e, "Failed to save."));
    } finally {
      setSaving(false);
    }
  }

  return (
    <>
      <header className="section">
        <h2>Pricings</h2>
        <p className="muted">Manage material rates and bulk price adjustments.</p>
      </header>

      <section className="dark-card">
        <div className="row-spread" style={{ alignItems: "center" }}>
          <div>
            <div style={{ fontWeight: 700 }}>Material pricing</div>
            <div className="muted small">{pricing?.unitNote ?? "All dimensions are in feet (ft)."}</div>
          </div>
          <button className="btn btn-accent" type="button" onClick={onSave} disabled={saving || loading || !pricing}>
            {saving ? "Saving..." : "Save changes"}
          </button>
        </div>

        {error ? (
          <div className="alert alert-danger" style={{ marginTop: 12 }}>
            {error}
          </div>
        ) : null}
        {message ? (
          <div className="alert alert-success" style={{ marginTop: 12 }}>
            {message}
          </div>
        ) : null}

        {loading ? (
          <p className="admin-loading" style={{ marginTop: 12 }}>
            <span className="admin-spinner" aria-hidden="true" />
            Loading…
          </p>
        ) : null}

        {pricing ? (
          <div style={{ marginTop: 16, paddingTop: 12, borderTop: "1px solid var(--admin-border)" }}>
            <div className="row-inline" style={{ flexWrap: "wrap", gap: 8 }}>
              <button type="button" className={section === "windows_aluminum" ? "btn btn-accent" : "btn btn-outline"} onClick={() => setSection("windows_aluminum")}>Windows · Aluminum</button>
              <button type="button" className={section === "windows_upvc" ? "btn btn-accent" : "btn btn-outline"} onClick={() => setSection("windows_upvc")}>Windows · uPVC</button>
              <button type="button" className={section === "glass" ? "btn btn-accent" : "btn btn-outline"} onClick={() => setSection("glass")}>Glass</button>
              <button type="button" className={section === "zigzag" ? "btn btn-accent" : "btn btn-outline"} onClick={() => setSection("zigzag")}>Zigzag fly mesh</button>
              <button type="button" className={section === "wardrobe_panel" ? "btn btn-accent" : "btn btn-outline"} onClick={() => setSection("wardrobe_panel")}>Wardrobe aluminum panel</button>
            </div>

            <div style={{ marginTop: 12 }}>
              <div className="muted small" style={{ fontWeight: 700, marginBottom: 6 }}>
                Increase / Decrease prices (all materials)
              </div>
              <div className="row-inline" style={{ flexWrap: "wrap", gap: 10, alignItems: "end" }}>
                <div style={{ minWidth: 180 }}>
                  <div className="row-inline" style={{ gap: 8 }}>
                    <button
                      type="button"
                      className={bulkDirection === "+" ? "btn btn-accent" : "btn btn-outline"}
                      onClick={() => setBulkDirection("+")}
                      disabled={saving}
                    >
                      +
                    </button>
                    <button
                      type="button"
                      className={bulkDirection === "-" ? "btn btn-accent" : "btn btn-outline"}
                      onClick={() => setBulkDirection("-")}
                      disabled={saving}
                    >
                      −
                    </button>
                  </div>
                </div>

                <div style={{ minWidth: 220 }}>
                  <label className="muted small" style={{ display: "block", fontWeight: 700, marginBottom: 6 }}>
                    Fixed / Percentage
                  </label>
                  <select
                    className="input"
                    value={bulkMode}
                    onChange={(e) => setBulkMode(e.target.value)}
                    disabled={saving}
                  >
                    <option value="fixed">Fixed numeric value</option>
                    <option value="percent">Percentage</option>
                  </select>
                </div>

                <div style={{ minWidth: 220 }}>
                  <label className="muted small" style={{ display: "block", fontWeight: 700, marginBottom: 6 }}>
                    Value
                  </label>
                  <input
                    className="input"
                    value={bulkValue}
                    onChange={(e) => setBulkValue(e.target.value)}
                    placeholder={bulkMode === "percent" ? "e.g. 10" : "e.g. 200"}
                    disabled={saving}
                    inputMode="decimal"
                  />
                </div>

                <button className="btn btn-outline" type="button" onClick={applyBulkAdjustment} disabled={saving}>
                  Apply
                </button>
              </div>
            </div>

              {section === "windows_aluminum" ? (
                <div className="mt-4 space-y-4">
                  <h3 className="mb-0 mt-0 text-base font-semibold text-[var(--admin-text)]">
                    Aluminum Windows (PKR / sq ft)
                  </h3>
                  {Object.entries(aluminumRates).map(([brandId, byGlazing]) => (
                    <div
                      key={brandId}
                      className="rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-elevated)] p-4 shadow-sm"
                    >
                      <div className="mb-3 text-sm font-bold text-[var(--admin-text)]">
                        {aluminumBrandLabel(brandId)}
                      </div>
                      {["single", "double"].map((gk) => {
                        const gauges = byGlazing?.[gk] ?? {};
                        const keys = Object.keys(gauges);
                        if (!keys.length) return null;
                        return (
                          <div
                            key={gk}
                            className="mb-4 rounded-lg border border-[var(--admin-border)] bg-[var(--admin-bg-deep)]/55 p-3 last:mb-0"
                          >
                            <div className="muted small mb-3 font-bold">{glazingLabel(gk)}</div>
                            <div className="grid grid-cols-[repeat(auto-fit,minmax(140px,1fr))] gap-3">
                              {keys.map((gaugeKey) => (
                                <label
                                  key={gaugeKey}
                                  className="flex min-w-0 flex-col gap-2 rounded-lg border border-[var(--admin-border)] bg-white p-3 text-xs text-[var(--admin-text-muted)]"
                                >
                                  <span className="font-semibold text-[var(--admin-text)]">{gaugeKey}</span>
                                  <input
                                    className="input"
                                    value={String(gauges[gaugeKey] ?? 0)}
                                    onChange={(e) =>
                                      setPricingAtPath(
                                        `aluminumRates.${brandId}.${gk}.${gaugeKey}`,
                                        e.target.value,
                                      )
                                    }
                                    disabled={saving}
                                    inputMode="decimal"
                                  />
                                </label>
                              ))}
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  ))}

                  <h3 className="mb-2 mt-6 text-base font-semibold text-[var(--admin-text)]">
                    Windows · Aluminum color add-ons (extra PKR / sq ft)
                  </h3>
                  <div style={{ overflowX: "auto" }}>
                    <table className="table">
                      <thead>
                        <tr>
                          <th style={{ minWidth: 220 }}>Finish</th>
                          <th style={{ width: 220 }}>Single</th>
                          <th style={{ width: 220 }}>Double</th>
                        </tr>
                      </thead>
                      <tbody>
                        {Object.entries(aluminumColorAddons).map(([id, row]) => (
                          <tr key={id}>
                            <td>{id.replaceAll("_", " ")}</td>
                            <td><input className="input" value={String(row?.single ?? 0)} onChange={(e) => setPricingAtPath(`aluminumColorAddons.${id}.single`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                            <td><input className="input" value={String(row?.double ?? 0)} onChange={(e) => setPricingAtPath(`aluminumColorAddons.${id}.double`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </div>
              ) : null}

              {section === "windows_upvc" ? (
                <div style={{ marginTop: 14 }}>
                  <h3 className="mb-2 mt-4 text-base font-semibold text-[var(--admin-text)]">Windows · uPVC profile matrix (PKR / sq ft)</h3>
                  {Object.entries(upvcPricing).map(([brandId, byGlazing]) => (
                    <div key={brandId} style={{ marginTop: 14 }}>
                      <div style={{ fontWeight: 700, marginBottom: 6 }}>{brandId.replaceAll("_", " ")}</div>
                      {["single", "double"].map((gk) => (
                        <div key={gk} style={{ marginBottom: 10 }}>
                          <div className="muted small" style={{ fontWeight: 700, marginBottom: 6 }}>{glazingLabel(gk)}</div>
                          <div style={{ overflowX: "auto" }}>
                            <table className="table">
                              <thead>
                                <tr>
                                  <th style={{ minWidth: 110 }}>Profile</th>
                                  <th>Sliding</th>
                                  <th>Hinged</th>
                                  <th>Fixed</th>
                                </tr>
                              </thead>
                              <tbody>
                                {["60mm", "70mm", "80mm"].map((profile) => (
                                  <tr key={profile}>
                                    <td>{profile}</td>
                                    {["sliding", "hinged", "fixed"].map((op) => (
                                      <td key={op}>
                                        <input
                                          className="input"
                                          value={String(byGlazing?.[gk]?.[profile]?.[op] ?? 0)}
                                          onChange={(e) => setPricingAtPath(`upvcPricing.${brandId}.${gk}.${profile}.${op}`, e.target.value)}
                                          disabled={saving}
                                          inputMode="decimal"
                                        />
                                      </td>
                                    ))}
                                  </tr>
                                ))}
                              </tbody>
                            </table>
                          </div>
                        </div>
                      ))}
                    </div>
                  ))}
                </div>
              ) : null}

              {section === "glass" ? (
                <div style={{ marginTop: 14 }}>
                  <h3 className="mb-2 mt-0 text-base font-semibold text-[var(--admin-text)]">Glass — clear (PKR / sq ft)</h3>
                  <div style={{ overflowX: "auto" }}>
                    <table className="table">
                      <thead>
                        <tr>
                          <th style={{ minWidth: 240 }}>Type</th>
                          <th>6mm (single)</th>
                          <th>8mm (single)</th>
                          <th>6-6-8 (double alu)</th>
                          <th>6-6-10 (double uPVC)</th>
                          <th>6-8-10 (double uPVC)</th>
                        </tr>
                      </thead>
                      <tbody>
                        {["nonTampered", "tampered"].map((tk) => (
                          <tr key={tk}>
                            <td style={{ fontWeight: 700 }}>{tk === "nonTampered" ? "Non tempered" : "Tempered"}</td>
                            <td><input className="input" value={String(glassPricing?.clear?.[tk]?.single?.["6mm"] ?? 0)} onChange={(e) => setPricingAtPath(`glassPricing.clear.${tk}.single.6mm`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                            <td><input className="input" value={String(glassPricing?.clear?.[tk]?.single?.["8mm"] ?? 0)} onChange={(e) => setPricingAtPath(`glassPricing.clear.${tk}.single.8mm`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                            <td><input className="input" value={String(glassPricing?.clear?.[tk]?.double?.["6_6_8sp_aluminum"] ?? 0)} onChange={(e) => setPricingAtPath(`glassPricing.clear.${tk}.double.6_6_8sp_aluminum`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                            <td><input className="input" value={String(glassPricing?.clear?.[tk]?.double?.["6_6_10sp_upvc"] ?? 0)} onChange={(e) => setPricingAtPath(`glassPricing.clear.${tk}.double.6_6_10sp_upvc`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                            <td><input className="input" value={String(glassPricing?.clear?.[tk]?.double?.["6_8_10sp_upvc"] ?? 0)} onChange={(e) => setPricingAtPath(`glassPricing.clear.${tk}.double.6_8_10sp_upvc`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>

                  <h3 className="mb-2 mt-6 text-base font-semibold text-[var(--admin-text)]">Glass — color add-ons (extra PKR / sq ft)</h3>
                  <div className="muted small" style={{ marginBottom: 10 }}>
                    Color add-ons are extra PKR / sq ft on top of clear glass.
                  </div>

                  <div style={{ marginTop: 10 }}>
                    <div style={{ fontWeight: 700, marginBottom: 6 }}>6mm color add-ons</div>
                    <div style={{ overflowX: "auto" }}>
                      <table className="table">
                        <thead>
                          <tr>
                            <th style={{ minWidth: 220 }}>Color</th>
                            <th style={{ width: 220 }}>Non Tampered</th>
                            <th style={{ width: 220 }}>Tampered</th>
                          </tr>
                        </thead>
                        <tbody>
                          {[
                            ["brown", "Brown"],
                            ["green", "Green"],
                            ["blue", "Blue"],
                            ["grey", "Grey"],
                            ["mercury_brown", "Mercury Brown"],
                            ["mercury_green", "Mercury Green"],
                            ["mercury_blue", "Mercury Blue"],
                            ["mercury_grey", "Mercury Grey"],
                          ].map(([ck, label]) => (
                            <tr key={ck}>
                              <td>{label}</td>
                              <td>
                                <input
                                  className="input"
                                  value={String(glassPricing?.colorAddons?.["6mm"]?.nonTampered?.[ck] ?? 0)}
                                  onChange={(e) => setPricingAtPath(`glassPricing.colorAddons.6mm.nonTampered.${ck}`, e.target.value)}
                                  disabled={saving}
                                  inputMode="decimal"
                                />
                              </td>
                              <td>
                                <input
                                  className="input"
                                  value={String(glassPricing?.colorAddons?.["6mm"]?.tampered?.[ck] ?? 0)}
                                  onChange={(e) => setPricingAtPath(`glassPricing.colorAddons.6mm.tampered.${ck}`, e.target.value)}
                                  disabled={saving}
                                  inputMode="decimal"
                                />
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  </div>

                  <div style={{ marginTop: 14 }}>
                    <div style={{ fontWeight: 700, marginBottom: 6 }}>8mm color add-ons</div>
                    <div style={{ overflowX: "auto" }}>
                      <table className="table">
                        <thead>
                          <tr>
                            <th style={{ minWidth: 220 }}>Color</th>
                            <th style={{ width: 220 }}>Non Tampered</th>
                            <th style={{ width: 220 }}>Tampered</th>
                          </tr>
                        </thead>
                        <tbody>
                          {[
                            ["brown", "Brown"],
                            ["green", "Green"],
                            ["blue", "Blue"],
                            ["grey", "Grey"],
                          ].map(([ck, label]) => (
                            <tr key={ck}>
                              <td>{label}</td>
                              <td>
                                <input
                                  className="input"
                                  value={String(glassPricing?.colorAddons?.["8mm"]?.nonTampered?.[ck] ?? 0)}
                                  onChange={(e) => setPricingAtPath(`glassPricing.colorAddons.8mm.nonTampered.${ck}`, e.target.value)}
                                  disabled={saving}
                                  inputMode="decimal"
                                />
                              </td>
                              <td>
                                <input
                                  className="input"
                                  value={String(glassPricing?.colorAddons?.["8mm"]?.tampered?.[ck] ?? 0)}
                                  onChange={(e) => setPricingAtPath(`glassPricing.colorAddons.8mm.tampered.${ck}`, e.target.value)}
                                  disabled={saving}
                                  inputMode="decimal"
                                />
                              </td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  </div>
                </div>
              ) : null}

              {section === "zigzag" ? (
                <div style={{ marginTop: 14 }}>
                  <h3 className="mb-2 mt-0 text-base font-semibold text-[var(--admin-text)]">Zigzag fly mesh add-on</h3>
                  <div className="muted small" style={{ marginBottom: 10 }}>
                    Extra PKR / sq ft for hinged windows (Aluminum & uPVC) when mesh (zigzag) is selected.
                  </div>
                  <div style={{ maxWidth: 420 }}>
                    <label className="muted small" style={{ display: "grid", gap: 6 }}>
                      <span style={{ fontWeight: 700 }}>Zigzag mesh add-on</span>
                      <input className="input" value={String(meshZigzagHingedPkrSqft)} onChange={(e) => setPricingAtPath("meshZigzagHingedPkrSqft", e.target.value)} disabled={saving} inputMode="decimal" />
                    </label>
                  </div>
                </div>
              ) : null}

              {section === "wardrobe_panel" ? (
                <div style={{ marginTop: 14 }}>
                  <h3 className="mb-2 mt-0 text-base font-semibold text-[var(--admin-text)]">Wardrobe aluminum panel — handle profile (PKR / sq ft)</h3>
                  <div style={{ overflowX: "auto" }}>
                    <table className="table">
                      <thead>
                        <tr>
                          <th style={{ minWidth: 220 }}>Profile</th>
                          <th style={{ width: 220 }}>Local</th>
                          <th style={{ width: 220 }}>Imported</th>
                        </tr>
                      </thead>
                      <tbody>
                        {Object.entries(aluminumPanelHandleProfiles).map(([pid, row]) => (
                          <tr key={pid}>
                            <td>{pid.replaceAll("_", " ")}</td>
                            <td><input className="input" value={String(row?.local ?? 0)} onChange={(e) => setPricingAtPath(`aluminumPanelHandleProfiles.${pid}.local`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                            <td><input className="input" value={String(row?.imported ?? 0)} onChange={(e) => setPricingAtPath(`aluminumPanelHandleProfiles.${pid}.imported`, e.target.value)} disabled={saving} inputMode="decimal" /></td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                </div>
              ) : null}
          </div>
        ) : null}
      </section>
    </>
  );
}

export default PricingsPage;
