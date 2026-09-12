import { useState } from 'react';
import { saveGaugeConfig } from '../../firebase/gaugeCalculator';
import { addWroughtIronConfig } from '../../data/gaugeCalculatorDefaults';
import { deleteGaugeSettingsRow, restoreGaugeSettingsRow } from '../../utils/gaugeSettingsDeletion';
import { gaugeMaterialId } from '../../utils/gaugeCalculator';

const FIELDS = {
  categories: [['name', 'Category name']],
  products: [['name', 'Product name'], ['categoryId', 'Category', 'categories'], ['description', 'Description']],
  gauges: [['name', 'Gauge name'], ['thicknessMm', 'Thickness (mm)', 'number'], ['weightPerFoot', 'Weight (kg/sq ft)', 'number']],
  materials: [['name', 'Material name'], ['ratePerKg', 'Rate (PKR/kg)', 'number']],
  rateOverrides: [['productId', 'Product', 'products'], ['gaugeId', 'Gauge', 'gauges'], ['materialId', 'Material', 'materials'], ['ratePerKg', 'Rate (PKR/kg)', 'number']],
};
const LABELS = { categories: 'Categories', products: 'Product types', gauges: 'Gauges', materials: 'Materials & rates', rateOverrides: 'Product rate overrides' };
export default function GaugeSettings({ config, onClose }) {
  const [draft, setDraft] = useState(() => ({ ...structuredClone(config), gauges: config.gauges.map((g) => ({ ...g, materialId: gaugeMaterialId(config, g) })) }));
  const [tab, setTab] = useState('gauges');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [deleted, setDeleted] = useState([]);
  const remove = (id) => {
    try {
      const result = deleteGaugeSettingsRow(draft, tab, id);
      setDraft(result.draft); setDeleted((rows) => [...rows, result.removed]); setError('');
    } catch (err) { setError(err.message); }
  };
  const undo = () => {
    try {
      const last = deleted.at(-1);
      setDraft(restoreGaugeSettingsRow(draft, last)); setTab(last.section);
      setDeleted((rows) => rows.slice(0, -1)); setError('');
    } catch (err) { setError(err.message); }
  };
  const update = (id, key, value) => setDraft((old) => ({ ...old, [tab]: old[tab].map((row) => row.id === id ? { ...row, [key]: value } : row) }));
  const add = () => setDraft((old) => ({ ...old, [tab]: [...old[tab], { id: crypto.randomUUID(), status: 'active', ...Object.fromEntries(FIELDS[tab].map(([key, , type]) => [key, type === 'number' ? '' : type ? old[type][0]?.id || '' : ''])), ...(tab === 'materials' ? { currency: 'PKR' } : {}), ...(tab === 'gauges' ? { materialId: '', weightPerFoot: null } : {}) }] }));
  const save = async (event) => {
    event.preventDefault(); setBusy(true); setError('');
    try {
      // Ignore untouched Add-record placeholders; partially filled rows still validate.
      const clean = { ...draft, gauges: draft.gauges.filter((row) => row.name || row.thicknessMm !== '' || (row.weightPerFoot !== '' && row.weightPerFoot !== null)) };
      await saveGaugeConfig(clean); onClose('Settings saved. Calculations now use the updated master data.');
    }
    catch (err) { setError(err.message); }
    finally { setBusy(false); }
  };
  return <section className="gc-card gc-settings" aria-label="Calculator settings">
    <div className="gc-section-heading"><div><span className="gc-eyebrow">MASTER DATA</span><h2>Calculator settings</h2></div><button type="button" onClick={() => onClose()} disabled={busy}>Close settings</button></div>
    <p>Manage exact weights and rates. Deactivate records to keep their references intact. Changes apply after saving.</p>
    <p>Delete removes a row from these settings when you save. Saved calculation history keeps its original values.</p>
    {deleted.length > 0 && <div className="gc-success" role="status">{deleted.length} {deleted.length === 1 ? 'row' : 'rows'} marked for deletion. <button type="button" disabled={busy} onClick={undo}>Undo last deletion</button></div>}
    <button type="button" disabled={busy} onClick={() => { setDraft(addWroughtIronConfig(draft)); setTab('gauges'); }}>Add Wrought Iron gauges</button>
    <div className="gc-tabs" aria-label="Settings sections">{Object.entries(LABELS).map(([key, label]) => <button type="button" key={key} aria-pressed={tab === key} onClick={() => setTab(key)}>{label}</button>)}</div>
    <form onSubmit={save} noValidate><fieldset disabled={busy}>
      {tab === 'rateOverrides' && <p>A product + gauge + material rate takes priority over the material's default rate.</p>}
      {!draft[tab].length && <p className="gc-empty">No {LABELS[tab].toLowerCase()} yet. Add a record to get started.</p>}
      {draft[tab].map((row) => <div className="gc-master-row" key={row.id}>
        {tab === 'gauges' && <label>Gauge material<select required value={row.materialId || ''} onChange={(e) => update(row.id, 'materialId', e.target.value)}><option value="">Select material</option>{draft.materials.map((m) => <option key={m.id} value={m.id}>{m.name}</option>)}</select></label>}
        {FIELDS[tab].map(([key, label, type]) => <label key={key}>{label}{type && type !== 'number' ? <select value={row[key]} onChange={(e) => update(row.id, key, e.target.value)} required>{draft[type].map((option) => <option key={option.id} value={option.id}>{option.name}{option.status === 'inactive' ? ' (inactive)' : ''}</option>)}</select> : <input required={key !== 'description' && key !== 'weightPerFoot'} type={type === 'number' ? 'number' : 'text'} min={type === 'number' ? '0.000001' : undefined} step="any" maxLength={key === 'description' ? 500 : 100} value={row[key] ?? ''} onChange={(e) => update(row.id, key, key === 'weightPerFoot' && e.target.value === '' ? null : type === 'number' && e.target.value !== '' ? Number(e.target.value) : e.target.value)} />}</label>)}
        <label>Status<select value={row.status} onChange={(e) => update(row.id, 'status', e.target.value)}><option value="active">Active</option><option value="inactive">Inactive</option></select></label>
        <div className="gc-row-delete"><button className="gc-delete" type="button" aria-label={`Delete ${row.name || (tab === 'rateOverrides' ? 'rate override' : 'empty row')}`} onClick={() => remove(row.id)}>Delete row</button></div>
      </div>)}
      <div className="gc-actions"><button type="button" onClick={add} disabled={draft[tab].length >= 200}>{tab === 'materials' ? '+ Add material' : '+ Add record'}</button><button className="gc-primary" type="submit">{busy ? 'Saving…' : 'Save settings'}</button></div>
    </fieldset></form>
    {error && <p className="gc-error" role="alert">{error}</p>}
  </section>;
}
