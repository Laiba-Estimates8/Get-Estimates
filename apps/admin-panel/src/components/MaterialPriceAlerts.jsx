import { useEffect, useState } from 'react';
import { watchMaterialPriceNotifications } from '../firebase/materialPriceNotifications';

const price = (value, field) => value == null ? 'Not set' : `${Number(value).toLocaleString('en-PK')}${/discount/i.test(field) ? '%' : ' PKR'}`;

export default function MaterialPriceAlerts() {
  const [rows, setRows] = useState([]);
  const [error, setError] = useState('');
  useEffect(() => watchMaterialPriceNotifications((next) => { setRows(next); setError(''); },
    () => setError('Price alerts could not be loaded. Retry by refreshing the page.')), []);
  return <details className="card mb-4">
    <summary className="cursor-pointer font-semibold" aria-live="polite">
      Material price alerts ({rows.length})
      {rows[0]?.changes?.[0] ? <span className="ml-2 text-sm font-normal">
        Latest: {rows[0].changes[0].material} · {price(rows[0].changes[0].oldPrice, rows[0].changes[0].field)} → {price(rows[0].changes[0].newPrice, rows[0].changes[0].field)}
      </span> : null}
    </summary>
    <div className="max-h-72 overflow-auto pt-3" aria-live="polite">
      {error ? <p role="alert">{error}</p> : rows.length === 0 ? <p className="muted">No material price changes recorded yet.</p> : rows.map((row) => <article key={row.id} className="border-b border-[var(--admin-border)] py-3">
        <p className="muted small">{row.createdAt?.toDate?.().toLocaleString('en-PK') || 'Price updated'}</p>
        <ul>{row.changes?.map((change, index) => <li key={`${change.field}-${index}`}>
          <strong>{change.material}</strong>: {price(change.oldPrice, change.field)} → {price(change.newPrice, change.field)}
        </li>)}</ul>
      </article>)}
    </div>
  </details>;
}
