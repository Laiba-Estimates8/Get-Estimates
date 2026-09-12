import { useState } from 'react';
import { addGaugeMaterial } from '../../firebase/gaugeCalculator';

export default function AddMaterial({ config, onClose, onSaved }) {
  const [name, setName] = useState('');
  const [rate, setRate] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const save = async (event) => {
    event.preventDefault(); setBusy(true); setError('');
    try { const id = await addGaugeMaterial(config, name, rate); onSaved(id); }
    catch (err) { setError(err.message); }
    finally { setBusy(false); }
  };
  return <section className="gc-card gc-settings" aria-label="Add material">
    <div className="gc-section-heading"><h2>Add material</h2><button type="button" disabled={busy} onClick={onClose}>Cancel</button></div>
    <p>Enter the material name and its price for one kilogram. Currency: PKR.</p>
    <form onSubmit={save}><fieldset disabled={busy}>
      <div className="gc-fields">
        <label>New material name<input autoFocus required maxLength={100} value={name} onChange={(e) => setName(e.target.value)} placeholder="e.g. Stainless steel" /></label>
        <label>New material rate (PKR/kg)<input required type="number" min="0.000001" step="any" value={rate} onChange={(e) => setRate(e.target.value)} placeholder="Price of 1 kg" /></label>
      </div>
      <button type="submit" className="gc-primary">{busy ? 'Saving material…' : 'Save material'}</button>
    </fieldset></form>
    {error && <p className="gc-error" role="alert">{error}</p>}
  </section>;
}
