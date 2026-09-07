import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import PricingsPage from './PricingsPage';
import { BRAND_ROWS, SINGLE_GAUGES, DOUBLE_GAUGES } from '../firebase/materialPricingV2';
import { listInstantEstimates, loadInstantEstimationData, saveInstantDesignRates, saveInstantEstimate } from '../firebase/instantEstimation';
import { calculateInstantLine, ESTIMATE_CATEGORIES, money, PILLAR_OPTIONS, productEstimateCategory } from '../utils/instantEstimation';
import './instantEstimation.css';

const initialInput = () => ({ id: crypto.randomUUID(), category: 'main_gate', productId: '', width: '', height: '', quantity: '1',
  pillar: 'without_ms_pillar', automatic: false, materialType: 'Aluminum', company: 'Chawla', operation: 'sliding_window',
  glazing: '0', gauge: '0.9mm', frameWidth: '60mm', frameColor: '0', glassColor: '0', glassThickness: '6mm', glassType: 'Non-Tempered', mesh: true, georgian: false });
const fieldClass = 'w-full rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] px-3 py-2.5 text-sm text-[var(--admin-text)]';
const cardClass = 'rounded-2xl border border-[var(--admin-border)] bg-[var(--admin-surface)] p-5 md:p-6';
function Field({ label, children }) { return <label className="grid gap-2 text-sm font-medium">{label}{children}</label>; }
function Select({ label, value, values, onChange }) {
  return <Field label={label}><select className={fieldClass} value={value} onChange={(event) => onChange(event.target.value)}>{values.map((item) => {
    const [id, text] = Array.isArray(item) ? item : [item, item]; return <option key={id} value={id}>{text}</option>;
  })}</select></Field>;
}

function DesignRates({ products, onSaved }) {
  const [category, setCategory] = useState('main_gate');
  const [search, setSearch] = useState('');
  const [editing, setEditing] = useState(null);
  const [rates, setRates] = useState({});
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');
  const rows = products.filter((p) => productEstimateCategory(p) === category && p.title.toLowerCase().includes(search.toLowerCase()));
  async function save() {
    setBusy(true); setMessage('');
    try { await saveInstantDesignRates(editing, rates); await onSaved(); setEditing(null); setMessage('Design prices updated. New estimate items use the new rates.'); }
    catch (error) { setMessage(error.message || 'Could not save pricing.'); }
    finally { setBusy(false); }
  }
  return <div className={`${cardClass} space-y-5`}><div><h2 className="text-xl font-semibold">Design prices</h2><p className="mt-1 text-sm text-[var(--admin-text-muted)]">These are the live product rates used by homeowner estimates. Saved estimate snapshots keep their original prices.</p></div>
    <div className="grid gap-4 md:grid-cols-2"><Select label="Category" value={category} values={ESTIMATE_CATEGORIES.filter(([id]) => id !== 'windows')} onChange={setCategory} /><Field label="Find a design"><input className={fieldClass} value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Search design title" /></Field></div>
    {message && <p role="status" className="rounded-xl border border-[var(--admin-border)] p-3 text-sm">{message}</p>}
    <div className="max-h-[480px] overflow-auto"><table className="w-full text-left text-sm"><thead><tr className="border-b border-[var(--admin-border)]"><th className="p-3">Design</th><th className="p-3">Current rate</th><th className="p-3">Action</th></tr></thead><tbody>{rows.map((p) => <tr key={p.productId} className="border-b border-[var(--admin-border)]"><td className="p-3">{p.title}</td><td className="p-3">{category === 'main_gate' ? PILLAR_OPTIONS.map(([key, label]) => <div key={key}>{label}: {p.materialPricesByPillar[key] ? `${money(p.materialPricesByPillar[key])}/sq ft` : 'Not set'}</div>) : p.materialPricePerSqft ? `${money(p.materialPricePerSqft)}/sq ft` : 'Not set'}</td><td className="p-3"><button type="button" className="btn btn-outline" onClick={() => { setEditing(p); setRates({ rate: p.materialPricePerSqft ?? '', ...p.materialPricesByPillar }); setMessage(''); }}>Edit prices</button></td></tr>)}</tbody></table>{!rows.length && <p className="p-6 text-sm">No matching product designs. <Link className="underline" to="/inspiration-gallery">Manage the gallery</Link>.</p>}</div>
    {editing && <div role="dialog" aria-modal="true" aria-label="Edit design prices" className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4"><div className={`${cardClass} max-h-[90vh] w-full max-w-lg space-y-4 overflow-auto bg-[var(--admin-bg-deep)]`}><h3 className="text-xl font-semibold">{editing.title}</h3><p className="text-sm">Saving changes the live homeowner pricing for this design.</p>{(productEstimateCategory(editing) === 'main_gate' ? [...PILLAR_OPTIONS.map(([key, label]) => [key, `${label} · PKR/sq ft`]), ['automatic', 'Automation · fixed PKR per gate']] : [['rate', 'Material rate · PKR/sq ft']]).map(([key, label]) => <Field key={key} label={label}><input className={fieldClass} type="number" min="0.01" step="any" value={rates[key] ?? ''} disabled={busy} onChange={(e) => setRates({ ...rates, [key]: e.target.value })} /></Field>)}{message && <p role="alert">{message}</p>}<div className="flex gap-3"><button type="button" className="btn btn-primary" disabled={busy} onClick={save}>{busy ? 'Saving…' : 'Save live prices'}</button><button type="button" className="btn btn-outline" disabled={busy} onClick={() => setEditing(null)}>Cancel</button></div></div></div>}
  </div>;
}

export default function InstantEstimationPage() {
  const [tab, setTab] = useState('create');
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const [input, setInput] = useState(initialInput);
  const [search, setSearch] = useState('');
  const [items, setItems] = useState([]);
  const [title, setTitle] = useState('Home improvement estimate');
  const [customer, setCustomer] = useState({ id: '', name: '', phone: '' });
  const [notes, setNotes] = useState('');
  const [estimateId, setEstimateId] = useState(() => crypto.randomUUID());
  const [saving, setSaving] = useState(false);
  const [history, setHistory] = useState([]);
  const [historyLoading, setHistoryLoading] = useState(false);
  async function refresh() {
    setLoading(true); setError('');
    try { setData(await loadInstantEstimationData()); }
    catch (err) { setError(err.message || 'Could not load pricing and homeowners.'); throw err; }
    finally { setLoading(false); }
  }
  useEffect(() => { let active = true; loadInstantEstimationData().then((value) => { if (active) setData(value); }).catch((err) => { if (active) setError(err.message); }).finally(() => { if (active) setLoading(false); }); return () => { active = false; }; }, []);
  async function changeTab(next) {
    setTab(next); setError(''); setSuccess('');
    if (next === 'saved') {
      setHistoryLoading(true);
      try { setHistory(await listInstantEstimates()); } catch (err) { setError(err.message || 'Could not load saved estimates.'); }
      finally { setHistoryLoading(false); }
    }
    if (next === 'create' && tab === 'pricing') refresh().catch(() => {});
  }
  const set = (key, value) => setInput((old) => ({ ...old, [key]: value }));
  const selectedProduct = data?.products.find((p) => p.productId === input.productId);
  const matches = data?.products.filter((p) => productEstimateCategory(p) === input.category && (p.productId === input.productId || p.title.toLowerCase().includes(search.toLowerCase()))) || [];
  let line = null; let calculationError = '';
  try { if (data) line = calculateInstantLine(input, selectedProduct, data.pricing); } catch (err) { calculationError = err.message; }
  const total = items.reduce((sum, item) => sum + item.totalPkr, 0);
  async function save() {
    setSaving(true); setError(''); setSuccess('');
    try { await saveInstantEstimate({ id: estimateId, customer, title, notes, items }); setSuccess('Estimate saved. You can reopen it from Saved estimates.'); }
    catch (err) { setError(err.message || 'Could not save. Try again; the same draft ID will be used.'); }
    finally { setSaving(false); }
  }
  function reset() { setItems([]); setInput(initialInput()); setCustomer({ id: '', name: '', phone: '' }); setNotes(''); setTitle('Home improvement estimate'); setEstimateId(crypto.randomUUID()); setSuccess(''); setError(''); }
  return <section className="instant-estimation space-y-6">
    <fieldset disabled={saving} className="contents" aria-label="Instant estimation workspace">
    <header className="flex flex-wrap items-start justify-between gap-4"><div><p className="text-xs font-semibold uppercase tracking-[0.15em] text-[var(--admin-accent)]">ESTIMATE WORKSPACE</p><h1 className="mt-2 text-3xl font-bold">Instant Estimation</h1><p className="mt-2 text-sm text-[var(--admin-text-muted)]">Build a clear, itemized estimate using your current design and material prices.</p></div><button className="btn btn-outline" disabled={loading || saving} onClick={() => refresh().catch(() => {})}>Refresh prices</button></header>
    <nav className="flex flex-wrap gap-2" aria-label="Instant estimation sections">{[['create', 'Create estimate'], ['saved', 'Saved estimates'], ['pricing', 'Manage pricing']].map(([key, label]) => <button key={key} type="button" disabled={saving} aria-pressed={tab === key} onClick={() => changeTab(key)} className={`rounded-xl border px-5 py-3 text-sm font-semibold ${tab === key ? 'border-[var(--admin-accent)] bg-[var(--admin-accent)] text-white' : 'border-[var(--admin-border)]'}`}>{label}</button>)}</nav>
    {error && <p role="alert" className="rounded-xl border border-red-400 p-4 text-red-600">{error}</p>}{success && <p role="status" className="rounded-xl border border-[var(--admin-accent)] p-4">{success}</p>}
    {loading ? <p role="status" className={cardClass}>Loading current prices and homeowners…</p> : !data ? <button className="btn btn-primary" onClick={() => refresh().catch(() => {})}>Retry loading</button> : tab === 'pricing' ? <div className="space-y-6"><DesignRates products={data.products} onSaved={refresh} /><details className={cardClass}><summary className="cursor-pointer text-xl font-semibold">Window material pricing</summary><div className="mt-4"><PricingsPage /></div></details></div> : tab === 'saved' ? <div className={cardClass}><h2 className="text-xl font-semibold">Recent estimates</h2><p className="mt-1 text-sm text-[var(--admin-text-muted)]">The 50 most recently updated drafts. Opening a draft preserves its saved price snapshot.</p>{historyLoading ? <p role="status" className="py-6">Loading estimates…</p> : !history.length ? <p className="py-8">No estimates saved yet. Create your first estimate to get started.</p> : <div className="overflow-x-auto"><table className="mt-5 w-full text-left text-sm"><thead><tr><th className="p-3">Estimate / customer</th><th className="p-3">Updated</th><th className="p-3">Total</th><th className="p-3">Action</th></tr></thead><tbody>{history.map((row) => <tr key={row.id} className="border-t border-[var(--admin-border)]"><td className="p-3"><strong>{row.title}</strong><p>{row.customer?.name}</p></td><td className="p-3">{row.updatedAt?.toDate?.().toLocaleDateString() || '—'}</td><td className="p-3">{money(row.totalPkr)}</td><td className="p-3"><button className="btn btn-outline" onClick={() => { if (items.length && !window.confirm('Replace the current workspace with this saved estimate?')) return; setEstimateId(row.id); setTitle(row.title); setCustomer(row.customer); setNotes(row.notes || ''); setItems(row.items); setTab('create'); setSuccess('Saved estimate opened.'); }}>Open</button></td></tr>)}</tbody></table></div>}</div> : <div className="grid items-start gap-6 xl:grid-cols-[minmax(0,1fr)_minmax(360px,0.9fr)]">
      <div className="space-y-5"><div className={`${cardClass} space-y-4`}><h2 className="text-lg font-semibold">1. Customer & project</h2><Field label="Estimate title"><input className={fieldClass} value={title} maxLength={150} onChange={(e) => { setTitle(e.target.value); setSuccess(''); }} /></Field><Select label="Homeowner" value={customer.id} values={[[ '', 'New / walk-in customer' ], ...data.homeowners.map((u) => [u.id, `${u.name} · ${u.phone}`])]} onChange={(id) => { const u = data.homeowners.find((p) => p.id === id); setCustomer(u ? { id: u.id, name: u.name, phone: u.phone } : { id: '', name: '', phone: '' }); setSuccess(''); }} />{!customer.id && <div className="grid gap-4 sm:grid-cols-2"><Field label="Customer name"><input className={fieldClass} value={customer.name} maxLength={120} onChange={(e) => { setCustomer({ ...customer, name: e.target.value }); setSuccess(''); }} /></Field><Field label="Phone (optional)"><input className={fieldClass} type="tel" value={customer.phone} maxLength={30} onChange={(e) => { setCustomer({ ...customer, phone: e.target.value }); setSuccess(''); }} /></Field></div>}</div>
      <div className={`${cardClass} space-y-4`}><h2 className="text-lg font-semibold">2. Add an item</h2><Select label="Category" value={input.category} values={ESTIMATE_CATEGORIES} onChange={(value) => { setInput({ ...initialInput(), category: value }); setSearch(''); }} />
        {input.category !== 'windows' && <><Field label="Search designs"><input className={fieldClass} value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Type a design name" /></Field><Select label="Design" value={input.productId} values={[[ '', 'Select a design' ], ...matches.map((p) => [p.productId, p.title])]} onChange={(value) => set('productId', value)} />{!matches.length && <p className="text-sm">No designs found in this category. Add a priced product in the gallery first.</p>}</>}
        {input.category === 'main_gate' && <><Select label="Pillar option" value={input.pillar} values={PILLAR_OPTIONS} onChange={(v) => set('pillar', v)} /><label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={input.automatic} onChange={(e) => set('automatic', e.target.checked)} />Add gate automation (fixed charge per gate)</label></>}
        {input.category === 'windows' && <div className="grid gap-4 sm:grid-cols-2"><Select label="Material" value={input.materialType} values={['Aluminum', 'UPVC']} onChange={(v) => setInput({ ...input, materialType: v, company: v === 'Aluminum' ? 'Chawla' : 'Pakistan', frameColor: '0' })} /><Select label="Brand / origin" value={input.company} values={input.materialType === 'Aluminum' ? BRAND_ROWS.map((b) => b.label) : ['Belgium (Decqunike)', 'German (Veka)', 'Turkey (Wintech)', 'China', 'Pakistan']} onChange={(v) => set('company', v)} /><Select label="Operation" value={input.operation} values={['sliding_window', 'fixed_window', 'hinged_window'].map((v) => [v, v.replace('_window', '')])} onChange={(v) => set('operation', v)} /><Select label="Glazing" value={input.glazing} values={[[ '0', 'Single glaze' ], [ '1', 'Double glaze' ]]} onChange={(v) => setInput({ ...input, glazing: v, gauge: v === '1' ? '1.6mm' : '0.9mm' })} />{input.materialType === 'Aluminum' ? <Select label="Gauge" value={input.gauge} values={input.glazing === '1' ? DOUBLE_GAUGES : SINGLE_GAUGES} onChange={(v) => set('gauge', v)} /> : <Select label="Frame width" value={input.frameWidth} values={['60mm', '70mm', '80mm']} onChange={(v) => set('frameWidth', v)} />}<Select label="Frame finish" value={input.frameColor} values={(input.materialType === 'Aluminum' ? ['White', 'Black', 'Silver', 'Champaign', 'Wooden', 'Texture', 'Black Anodize', 'Custom color'] : ['White', 'Black', 'Grey', 'Wooden']).map((v, i) => [String(i), v])} onChange={(v) => set('frameColor', v)} /><Select label="Glass" value={input.glassType} values={['Non-Tempered', 'Tempered']} onChange={(v) => set('glassType', v)} /><Select label="Glass thickness" value={input.glassThickness} values={['6mm', '8mm']} onChange={(v) => setInput({ ...input, glassThickness: v, glassColor: '0' })} /><Select label="Glass colour" value={input.glassColor} values={(input.glassThickness === '8mm' ? ['Clear', 'Brown', 'Green', 'Blue', 'Grey'] : ['Clear']).map((v, i) => [String(i), v])} onChange={(v) => set('glassColor', v)} /><label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={input.mesh} onChange={(e) => set('mesh', e.target.checked)} />Include mesh</label>{input.materialType === 'Aluminum' && input.glazing === '1' && <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={input.georgian} onChange={(e) => set('georgian', e.target.checked)} />Georgian bar</label>}</div>}
        <div className="grid grid-cols-3 gap-3">{[['width', 'Width / length (ft)'], ['height', 'Height / depth (ft)'], ['quantity', 'Quantity']].map(([key, label]) => <Field key={key} label={label}><input className={fieldClass} type="number" min={key === 'quantity' ? 1 : 0.01} step={key === 'quantity' ? 1 : 'any'} value={input[key]} onChange={(e) => set(key, e.target.value)} /></Field>)}</div>
        <div className="rounded-xl bg-[var(--admin-accent-soft)] p-4" aria-live="polite">{line ? <><p className="text-sm">{line.area.toFixed(2)} sq ft × {line.quantity} item(s){line.rate ? ` · ${money(line.rate)}/sq ft` : ''}</p>{line.automation > 0 && <p className="text-sm">Automation: {money(line.automation)} per gate</p>}<p className="mt-2 text-2xl font-bold">{money(line.totalPkr)}</p></> : <p className="text-sm">{calculationError}</p>}</div><button className="btn btn-primary w-full" disabled={!line || items.length >= 100 || saving} onClick={() => { setItems([...items, line]); setInput({ ...input, id: crypto.randomUUID() }); setSuccess(''); }}>Add to estimate</button>
      </div></div>
      <div className="space-y-4 xl:sticky xl:top-6"><div id="instant-estimate-print" className={`${cardClass} space-y-5`}><div className="flex justify-between gap-3"><div><p className="text-xs font-semibold tracking-widest text-[var(--admin-accent)]">GET ESTIMATES</p><h2 className="mt-2 text-2xl font-bold">{title || 'Your estimate'}</h2></div><span className="text-xs text-[var(--admin-text-muted)]">DRAFT<br />PKR</span></div><div className="border-y border-[var(--admin-border)] py-3 text-sm"><p className="font-semibold">{customer.name || 'Choose a customer'}</p><p>{customer.phone}</p><p className="mt-1 text-xs">Reference: {estimateId.slice(0, 8).toUpperCase()}</p></div>{!items.length ? <p className="py-10 text-center text-sm text-[var(--admin-text-muted)]">Your estimate starts here.<br />Add a design or a window to see the breakdown.</p> : <ol className="divide-y divide-[var(--admin-border)]">{items.map((item, index) => <li key={item.id} className="py-4"><div className="flex justify-between gap-3"><p className="font-semibold">{index + 1}. {item.title}</p><strong className="whitespace-nowrap">{money(item.totalPkr)}</strong></div><p className="mt-1 text-sm text-[var(--admin-text-muted)]">{item.width} × {item.height} ft · Qty {item.quantity}{item.rate ? ` · ${money(item.rate)}/sq ft` : ` · ${item.options.company}`}</p>{item.automation > 0 && <p className="text-xs">Automation included: {money(item.automation)} per gate</p>}<button className="instant-no-print mt-2 text-xs underline" disabled={saving} onClick={() => { setItems(items.filter((row) => row.id !== item.id)); setSuccess(''); }}>Remove item</button></li>)}</ol>}<div className="flex justify-between border-t border-[var(--admin-border)] pt-5 text-xl font-bold"><span>Estimated total</span><span>{money(total)}</span></div><p className="text-xs text-[var(--admin-text-muted)]">Indicative estimate based on the selected dimensions and prices. Final quotation depends on site measurements and confirmed scope.</p>{notes && <p className="whitespace-pre-wrap text-sm">{notes}</p>}</div><Field label="Scope notes (optional)"><textarea className={fieldClass} rows={3} value={notes} maxLength={2000} onChange={(e) => { setNotes(e.target.value); setSuccess(''); }} placeholder="Location, installation requirements, or other agreed scope" /></Field><div className="flex flex-wrap gap-2"><button className="btn btn-primary" disabled={saving || !items.length || !customer.name.trim() || !title.trim()} onClick={save}>{saving ? 'Saving…' : 'Save estimate'}</button><button className="btn btn-outline" disabled={!items.length || saving} onClick={() => window.print()}>Print / Save PDF</button><button className="btn btn-outline" disabled={saving} onClick={() => { if (!items.length || window.confirm('Start a new estimate? Save the current draft first if you want to keep it.')) reset(); }}>New estimate</button></div><p className="text-xs text-[var(--admin-text-muted)]">Saved drafts stay in this admin workspace. Printing or saving does not send a notification to the customer.</p></div>
    </div>}
    </fieldset>
  </section>;
}
