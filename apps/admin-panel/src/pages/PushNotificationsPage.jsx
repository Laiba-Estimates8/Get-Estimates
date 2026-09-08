import { useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { loadPushRecipients, queuePushNotifications, watchPushDelivery } from '../firebase/pushNotifications';
import { matchesPushRecipient, PUSH_RECIPIENT_GROUPS, pushDeliveryLabel, validatePushNotification } from '../utils/pushNotifications';
import logo from '../../../homeowner-app/assets/images/ls_page_3_logo.png';

export default function PushNotificationsPage() {
  const [params, setParams] = useSearchParams();
  const audience = params.get('audience') === 'professional' ? 'professional' : 'homeowner';
  return <NotificationComposer key={audience} audience={audience} onAudienceChange={(next) => setParams(next === 'professional' ? { audience: next } : {})} />;
}

function NotificationComposer({ audience, onAudienceChange }) {
  const professional = audience === 'professional';
  const recipientsLabel = professional ? 'professionals' : 'homeowners';
  const recipientLabel = professional ? 'professional' : 'homeowner';
  const appName = professional ? 'Get Estimates +' : 'Get Estimates';
  const [professionalRole, setProfessionalRole] = useState('all');
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [loadError, setLoadError] = useState('');
  const [reload, setReload] = useState(0);
  const [selected, setSelected] = useState([]);
  const [search, setSearch] = useState('');
  const [group, setGroup] = useState('all');
  const [device, setDevice] = useState('all');
  const [now, setNow] = useState(() => Date.now());
  const [title, setTitle] = useState('');
  const [message, setMessage] = useState('');
  const [draft, setDraft] = useState(null);
  const [busy, setBusy] = useState(false);
  const [started, setStarted] = useState(false);
  const [progress, setProgress] = useState(0);
  const [error, setError] = useState('');
  const [done, setDone] = useState(false);
  const [delivery, setDelivery] = useState({});
  const [deliveryError, setDeliveryError] = useState('');
  useEffect(() => {
    if (!started || !draft) return undefined;
    return watchPushDelivery(draft, setDelivery, () => setDeliveryError('Could not read delivery results. Check Firebase notification service logs.'));
  }, [started, draft]);
  const sending = useRef(false);
  useEffect(() => {
    const timer = setInterval(() => setNow(Date.now()), 60000);
    return () => clearInterval(timer);
  }, []);
  useEffect(() => {
    let active = true;
    loadPushRecipients({ audience }).then((rows) => { if (active) setUsers(rows); })
      .catch(() => { if (active) setLoadError(`Could not load ${recipientsLabel}. Check your connection and admin permissions.`); })
      .finally(() => { if (active) setLoading(false); });
    return () => { active = false; };
  }, [reload, audience, recipientsLabel]);
  const audienceUsers = users.filter((user) => professionalRole === 'all' || user.professionalRoles?.includes(professionalRole));
  const visible = audienceUsers.filter((user) => matchesPushRecipient(user, group, device, now) && `${user.name} ${user.phone}`.toLowerCase().includes(search.trim().toLowerCase()));
  const visibleIds = new Set(visible.map((user) => user.id));
  const hiddenSelected = selected.filter((id) => !visibleIds.has(id)).length;
  const inputClass = 'w-full rounded-xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-3 text-[var(--admin-text)]';
  const review = (event) => {
    event.preventDefault();
    setError('');
    try {
      validatePushNotification(title, message, selected);
      setDelivery({}); setDeliveryError('');
      setDraft({ campaignId: crypto.randomUUID(), title, message, audience, recipients: [...selected] });
    } catch (err) { setError(err.message); }
  };
  const send = async () => {
    if (sending.current) return;
    sending.current = true; setBusy(true); setStarted(true); setError('');
    try { await queuePushNotifications(draft, setProgress); setDone(true); }
    catch { setError('Sending stopped. Some notifications may already be queued. Retry below to continue safely without creating duplicates. Check your connection and admin permissions.'); }
    finally { sending.current = false; setBusy(false); }
  };
  return <section className="space-y-6 p-4 md:p-8">
    <header><h1 className="text-3xl font-bold">Notifications</h1><p className="mt-2 text-[var(--admin-text-muted)]">{professional ? 'Send announcements and updates to fabricators, designers, and architects.' : 'Share offers, new designs, and updates directly with homeowners.'}</p></header>
    <div className="space-y-2">
      <div role="group" aria-label="Notification audience" className="inline-flex max-w-full gap-1 rounded-2xl border border-[var(--admin-border)] bg-[var(--admin-bg-deep)] p-1">
        {[['homeowner', 'Homeowners'], ['professional', 'Fabricators / Designers']].map(([value, label]) => <button key={value} type="button" aria-pressed={audience === value} disabled={busy} onClick={() => { if (value !== audience) onAudienceChange(value); }} className={`rounded-xl px-4 py-3 text-sm font-semibold transition-colors disabled:opacity-50 ${audience === value ? 'bg-[var(--admin-accent)] text-white shadow-sm' : 'text-[var(--admin-text-muted)] hover:bg-[var(--admin-bg)]'}`}>{label}</button>)}
      </div>
      <p className="text-xs text-[var(--admin-text-muted)]">{professional ? 'Get Estimates+ app · Includes architects.' : 'Get Estimates homeowner app.'} Switching audience starts a new notification and clears the selection.</p>
    </div>
    <div className="grid gap-6 xl:grid-cols-2">
      <form onSubmit={review} className="space-y-5 rounded-2xl border border-[var(--admin-border)] p-6">
        <fieldset disabled={Boolean(draft)} className="space-y-5 disabled:opacity-70">
          <label className="block font-medium">Notification title<input className={`${inputClass} mt-2`} value={title} maxLength={80} onChange={(e) => setTitle(e.target.value)} placeholder={professional ? "Stay connected with Get Estimates+" : "Fresh ideas for your dream home"} required /><span className="text-xs">{title.length}/80</span></label>
          <label className="block font-medium">Message<textarea className={`${inputClass} mt-2`} rows={4} value={message} maxLength={300} onChange={(e) => setMessage(e.target.value)} placeholder={professional ? "Keep your portfolio up to date and explore your professional workspace." : "Explore our latest gate designs and find your perfect match."} required /><span className="text-xs">{message.length}/300</span></label>
          <div className="flex flex-wrap items-center justify-between gap-3"><h2 className="font-semibold">Recipients · {selected.length} selected</h2><button type="button" className="text-sm underline" disabled={!selected.length} onClick={() => setSelected([])}>Clear selection</button></div>
          <button type="button" disabled={loading || Boolean(loadError) || !users.length} className="w-full rounded-xl bg-[var(--admin-accent)] px-4 py-3 font-semibold text-white disabled:opacity-50" onClick={() => { setGroup('all'); setProfessionalRole('all'); setDevice('all'); setSearch(''); setSelected(users.map((user) => user.id)); }}>Select every {recipientLabel} ({users.length})</button>
          <p className="text-sm text-[var(--admin-text-muted)]">Only checked recipients receive this message. Select every {recipientLabel} includes all signup dates and accounts without a registered phone.</p>
          {professional && <label className="block text-sm font-medium">Professional category<select className={`${inputClass} mt-2`} value={professionalRole} onChange={(event) => { setProfessionalRole(event.target.value); setSelected([]); }}><option value="all">All professionals</option><option value="fabricator">Fabricators</option><option value="architect">Designers / Architects</option></select></label>}
          <div className="grid grid-cols-2 gap-2 sm:grid-cols-3" aria-label="Signup categories">
            {PUSH_RECIPIENT_GROUPS.map((category) => <button key={category.id} type="button" aria-pressed={group === category.id} title={category.description || category.label} disabled={loading || Boolean(loadError)} onClick={() => { setGroup(category.id); setSelected([]); }} className={`rounded-xl border p-3 text-left disabled:opacity-50 ${group === category.id ? 'border-[var(--admin-accent)] bg-[var(--admin-accent)] text-white' : 'border-[var(--admin-border)]'}`}><span className="block text-sm font-medium">{category.label}</span><span className="mt-1 block text-lg font-semibold">{loading || loadError ? '—' : audienceUsers.filter((user) => matchesPushRecipient(user, category.id, device, now)).length}</span></button>)}
          </div>
          <p className="text-xs text-[var(--admin-text-muted)]">{PUSH_RECIPIENT_GROUPS.find((category) => category.id === group)?.description || `Filter ${recipientsLabel} by signup date.`} Filters do not select recipients. Switching a category or delivery filter clears the selection. Recent signup groups overlap.</p>
          <label className="block text-sm font-medium">Delivery category<select className={`${inputClass} mt-2`} value={device} onChange={(event) => { setDevice(event.target.value); setSelected([]); }}><option value="all">All delivery types</option><option value="registered">Device registered</option><option value="inbox">Inbox only</option></select></label>
          <input aria-label={`Search ${recipientsLabel}`} className={inputClass} placeholder="Search name or phone" value={search} onChange={(e) => setSearch(e.target.value)} />
          <div className="flex flex-wrap items-center justify-between gap-3 text-sm"><span>{visible.length} matching {recipientsLabel}</span><button type="button" className="rounded-lg border border-[var(--admin-accent)] px-3 py-2 font-semibold text-[var(--admin-accent)] disabled:opacity-50" disabled={loading || Boolean(loadError) || !visible.length} onClick={() => setSelected(visible.map((user) => user.id))}>Select all matching</button></div>
          {hiddenSelected > 0 && <p role="status" className="text-sm">{hiddenSelected} selected {recipientsLabel} are outside the current search. “Select all matching” replaces your selection.</p>}
          {loading ? <p role="status">Loading {recipientsLabel}…</p> : loadError ? <div role="alert"><p>{loadError}</p><button type="button" className="underline" onClick={() => { setLoadError(''); setLoading(true); setReload((value) => value + 1); }}>Retry loading</button></div> : <div className="max-h-64 overflow-auto rounded-xl border border-[var(--admin-border)]">
            {visible.length === 0 && <p className="p-4">No {recipientsLabel} found.</p>}
            {visible.map((user) => <label key={user.id} className="flex cursor-pointer items-center gap-3 border-b border-[var(--admin-border)] p-3"><input type="checkbox" checked={selected.includes(user.id)} onChange={(e) => setSelected(e.target.checked ? [...selected, user.id] : selected.filter((id) => id !== user.id))} /><span className="min-w-0 flex-1"><span className="block truncate font-medium">{user.name}</span><span className="text-xs">{user.phone}</span>{professional && <span className="block text-xs">{user.professionalRoles.map((role) => role === 'fabricator' ? 'Fabricator' : 'Designer / Architect').join(' / ')}</span>}<span className="block text-xs text-[var(--admin-text-muted)]">{user.signedUpAt && user.signedUpAt <= now ? `Signed up ${new Date(user.signedUpAt).toLocaleDateString()}` : 'Signup date unavailable'}</span></span><span className="text-xs">{user.hasDevice ? 'Device registered' : 'Inbox only'}</span></label>)}
          </div>}
          <p className="text-xs text-[var(--admin-text-muted)]">All selected {recipientsLabel} receive an inbox message. Phone alerts require a registered device and notification permission.</p>
          <button disabled={loading || Boolean(loadError) || !selected.length} className="rounded-xl bg-[var(--admin-accent)] px-5 py-3 font-semibold text-white disabled:opacity-50">Review notification</button>
        </fieldset>
      </form>
      <div className="space-y-5">
        <div className="rounded-3xl bg-gradient-to-br from-slate-700 via-teal-900 to-slate-900 p-6 pb-16 text-white sm:p-10"><p className="text-xs uppercase tracking-widest text-white/70">Phone preview</p><p className="mt-8 text-5xl font-light">10:08</p><p className="mt-2 text-sm text-white/70">{professional ? 'Stay connected to your next opportunity' : 'Your next home idea starts here'}</p><div className="mt-8 flex items-start gap-3 rounded-3xl bg-white/90 p-5 text-slate-900 shadow-xl"><img src={logo} alt={appName} className="h-12 w-12 rounded-xl bg-white object-contain p-1" /><div className="min-w-0"><p className="text-xs text-slate-600">{appName} · now</p><p className="mt-2 break-words font-semibold">{title.trim() || 'Your notification title'}</p><p className="mt-1 whitespace-pre-wrap break-words text-sm">{message.trim() || 'Your message will appear here.'}</p></div></div><p className="mt-5 text-xs text-white/60">Appearance varies by phone and notification settings. Tap opens the app’s notification inbox.</p></div>
        {draft && <div className="space-y-4 rounded-2xl border border-[var(--admin-border)] p-6" aria-live="polite"><h2 className="text-xl font-semibold">{done ? 'Inbox messages saved' : `Send to ${draft.recipients.length} ${recipientsLabel}?`}</h2><p>{done ? `${progress} inbox messages saved. See the live push results below. Firebase acceptance does not confirm display on a phone.` : `This sends a real notification to the selected ${recipientsLabel}.`}</p>{started && <p>{progress} / {draft.recipients.length} queued</p>}{!done && <div className="flex gap-3"><button type="button" disabled={busy} onClick={send} className="rounded-xl bg-[var(--admin-accent)] px-5 py-3 font-semibold text-white disabled:opacity-50">{busy ? 'Sending…' : started ? 'Retry remaining' : 'Send notification'}</button>{!started && <button type="button" onClick={() => setDraft(null)} className="px-4 underline">Edit</button>}</div>}{done && <button type="button" className="underline" onClick={() => { setDraft(null); setDone(false); setStarted(false); setProgress(0); setTitle(''); setMessage(''); }}>Create another notification</button>}</div>}
        {started && draft && <div className="space-y-3 rounded-2xl border border-[var(--admin-border)] p-6" aria-live="polite"><h2 className="text-xl font-semibold">Phone alert results</h2><p className="text-sm text-[var(--admin-text-muted)]">{Object.values(delivery).filter((item) => ['accepted', 'partial'].includes(item.status)).length} / {draft.recipients.length} {recipientsLabel} have a push accepted by Firebase. Missing device registrations require opening the updated app. Notification permission is controlled on each phone.</p>{deliveryError && <p role="alert">{deliveryError}</p>}<ul className="max-h-72 divide-y divide-[var(--admin-border)] overflow-auto">{draft.recipients.map((id) => <li key={id} className="py-3"><p className="font-medium">{users.find((user) => user.id === id)?.name || recipientLabel}</p><p className="text-sm">{pushDeliveryLabel(delivery[id])}</p></li>)}</ul></div>}
        {error && <p role="alert" className="rounded-xl border border-red-400 p-4 text-red-600">{error}</p>}
      </div>
    </div>
  </section>;
}
