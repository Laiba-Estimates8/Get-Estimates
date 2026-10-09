// Uses the existing server-owned Support queue; never writes Firestore directly.
const endpoint = import.meta.env?.VITE_SUPPORT_CHAT_INGRESS_URL || 'https://supportchatingress-75jmi7fe7q-uc.a.run.app';

export async function saveEstimateRequest({ requestId, category, contact, rows }, fetcher = fetch) {
  const response = await fetcher(endpoint, {
    method: 'POST',
    signal: AbortSignal.timeout(30000),
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      sessionId: requestId,
      handoff: true,
      clientSource: 'website_estimate_form',
      message: `Estimate request: ${category.name}`,
      pageUrl: `https://getestimates.pk/estimate-request/?category=${category.id}`,
      pageTitle: `${category.name} estimate request`,
      userProfile: { fullName: contact.name.trim(), whatsappNumber: rows.find(([key]) => key === 'WhatsApp')[1] },
      customerContext: { formVersion: 1, category: category.id, fields: Object.fromEntries(rows), contactConsent: true },
      history: rows.map(([label, value]) => ({ role: 'user', content: `${label}: ${value}` })),
    }),
  });
  const result = await response.json().catch(() => null);
  if (!response.ok || result?.ok !== true || !result.threadId || !result.ticketId) {
    throw new Error('Your request could not be confirmed as saved. Your details are still here; please retry.');
  }
  return result;
}
