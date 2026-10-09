import { useRef, useState } from 'react';
import { categories, newItem, requestSummary, units, validateRequest } from './formSchema';
import { saveEstimateRequest } from '../../lib/estimateRequestApi';
import './estimateRequest.css';

export function EstimateRequestPage() {
  const [categoryId, setCategoryId] = useState(() => new URLSearchParams(window.location.search).get('category') || '');
  const category = categories.find(c => c.id === categoryId);
  const [contact, setContact] = useState({ name: '', phone: '', city: '', area: '', stage: '', time: '', notes: '', consent: false });
  const [details, setDetails] = useState({});
  const [items, setItems] = useState([newItem()]);
  const [review, setReview] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [saved, setSaved] = useState(null);
  const requestId = useRef(`estimate_${crypto.randomUUID()}`);
  const lock = useRef(false);
  const rows = category ? requestSummary(category, contact, details, items) : [];
  const set = (key, value) => setContact(old => ({ ...old, [key]: value }));
  const updateItem = (index, patch) => setItems(old => old.map((item, i) => i === index ? { ...item, ...patch } : item));
  const goReview = event => {
    event.preventDefault();
    const problem = validateRequest(category, contact, details, items);
    setError(problem);
    if (!problem) { setReview(true); window.scrollTo(0, 0); }
  };
  async function submit() {
    if (lock.current) return;
    lock.current = true; setBusy(true); setError('');
    try { setSaved(await saveEstimateRequest({ requestId: requestId.current, category, contact, rows })); }
    catch (err) { setError(err.message); }
    finally { lock.current = false; setBusy(false); window.scrollTo(0, 0); }
  }
  const input = (key, label, required = true, type = 'text') => <label>{label}{!required && <small>Optional</small>}<input name={key} type={type} required={required} maxLength={key === 'phone' ? 25 : 100} value={contact[key]} onChange={e => set(key, e.target.value)} autoComplete={{ name: 'name', phone: 'tel', city: 'address-level2' }[key] || 'off'} /></label>;
  return <main className="ge-request">
    <header className="ge-request-top"><a href="/" target="_self"><img src="/get-estimates-logo.png?v=2" alt="Get Estimates" /></a><a href="https://wa.me/923111780222">Contact Support ↗</a></header>
    <div className="ge-request-layout"><aside><span className="ge-request-eyebrow">MADE FOR YOUR HOME</span><h1>Your project.<br />A clearer estimate.</h1><p>Share the details once. Our Support Team will review your measurements, materials and requirements before confirming the exact price.</p><ol><li>Fill in your project details</li><li>Review and submit</li><li>Support reviews your request</li></ol><p className="ge-request-note">Not sure about a measurement or material? Choose measurement help or “Please advise”.</p></aside>
    <section className="ge-request-card" aria-label="Estimate request form">
    {saved ? <div role="status"><span className="ge-request-eyebrow">REQUEST SAVED</span><h2>Thank you, {contact.name}.</h2><p>Your {category.name.toLowerCase()} request is saved in our Support queue for review. The team will contact you on your provided WhatsApp number.</p><p className="ge-request-reference">Reference: <strong>{saved.ticketId}</strong></p><p>Prices and appointments will be confirmed by Support.</p><a className="ge-request-primary" href={`https://wa.me/923111780222?text=${encodeURIComponent(`My ${category.name} estimate request reference is ${saved.ticketId}. I would like to share photos or discuss my request.`)}`} target="_blank" rel="noreferrer">Send photos / chat on WhatsApp ↗</a></div> : <>
    <span className="ge-request-eyebrow">{review ? 'STEP 2 OF 2 · REVIEW' : 'STEP 1 OF 2 · PROJECT DETAILS'}</span><h2>{review ? 'Check your request' : category ? `${category.name} estimate` : 'What are you planning?'}</h2>
    {error && <p className="ge-request-error" role="alert">{error}</p>}
    {review ? <><dl className="ge-request-review">{rows.map(([label, value]) => <div key={label}><dt>{label}</dt><dd>{value}</dd></div>)}</dl><p>Optional reference photos can be sent on WhatsApp after you submit. Your request will be saved for Support to review.</p><div className="ge-request-actions"><button disabled={busy} onClick={() => { setReview(false); setError(''); }}>Edit details</button><button className="ge-request-primary" disabled={busy} onClick={submit}>{busy ? 'Saving request…' : 'Submit to Support'}</button></div></> :
    <form onSubmit={goReview}>
      <label>Category<select required value={category?.id || ''} onChange={e => { setCategoryId(e.target.value); setDetails({}); setItems([newItem()]); setError(''); }}><option value="">Choose a category</option>{categories.map(c => <option key={c.id} value={c.id}>{c.name}</option>)}</select></label>
      {category && <>
        <fieldset><legend>01 · Your contact details</legend><div className="ge-request-grid">{input('name', 'Your name')}{input('phone', 'WhatsApp number', true, 'tel')}{input('city', 'City')}{input('area', 'Area / housing society')}</div><label>Project stage<select required value={contact.stage} onChange={e => set('stage', e.target.value)}><option value="">Select stage</option><option>New installation / build</option><option>Renovation / replacement</option></select></label></fieldset>
        <fieldset><legend>02 · Measurements</legend><p>Use decimals, for example 7.5 ft for 7 ft 6 in. Add another item for a different size, room or cabinet run.</p>{items.map((item, i) => <div className="ge-request-item" key={i}><div className="ge-request-item-title"><strong>Item {i + 1}</strong>{items.length > 1 && <button type="button" onClick={() => setItems(old => old.filter((_, j) => j !== i))}>Remove item {i + 1}</button>}</div><label>Item / room description <small>Optional</small><input maxLength={80} value={item.label} onChange={e => updateItem(i, { label: e.target.value })} /></label><label className="ge-request-check"><input type="checkbox" checked={item.unknown} onChange={e => updateItem(i, { unknown: e.target.checked })} />Measurement help needed</label><div className="ge-request-grid">{!item.unknown && category.dimensions.map((label, j) => <label key={label}>{label}<input aria-label={`Item ${i + 1} ${label}`} type="number" min="0.001" max="100000" step="any" required value={item.values[j]} onChange={e => updateItem(i, { values: item.values.map((value, k) => j === k ? e.target.value : value) })} /></label>)}{!item.unknown && <label>Unit<select value={item.unit} onChange={e => updateItem(i, { unit: e.target.value })}>{units.map(unit => <option key={unit}>{unit}</option>)}</select></label>}<label>Quantity<input type="number" min="1" max="100" step="1" required value={item.quantity} onChange={e => updateItem(i, { quantity: e.target.value })} /></label></div></div>)}<button type="button" disabled={items.length >= 10} onClick={() => setItems(old => [...old, newItem()])}>+ Add another item</button></fieldset>
        <fieldset><legend>03 · {category.name} requirements</legend><div className="ge-request-grid">{category.fields.map(field => <label key={field.key}>{field.label}{!field.required && <small>Optional</small>}{field.options ? <select required={field.required} value={details[field.key] || ''} onChange={e => setDetails(old => ({ ...old, [field.key]: e.target.value }))}><option value="">Select an option</option>{field.options.map(option => <option key={option}>{option}</option>)}</select> : <input maxLength={160} required={field.required} value={details[field.key] || ''} onChange={e => setDetails(old => ({ ...old, [field.key]: e.target.value }))} />}</label>)}</div>{input('time', 'Preferred completion time', false)}<label>Design preferences / additional notes <small>Optional</small><textarea maxLength={1000} rows="4" value={contact.notes} onChange={e => set('notes', e.target.value)} /></label><p>Have photos or drawings? You can send them on WhatsApp with your request reference after submitting.</p></fieldset>
        <label className="ge-request-check"><input type="checkbox" required checked={contact.consent} onChange={e => set('consent', e.target.checked)} />I agree that Get Estimates may save these details and contact me about this request.</label><p className="ge-request-privacy"><a href="/privacy-policy/" target="_blank" rel="noreferrer">Privacy policy</a> · No payment is collected here.</p><button className="ge-request-primary" type="submit">Review details →</button>
      </>}
    </form>}
    </>}
    </section></div><footer className="ge-request-footer">Get Estimates · Thoughtful planning starts with the right details.</footer>
  </main>;
}
