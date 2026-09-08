// Shared shape consumed by the homeowner Saved -> My Estimates repository.
export function customerEstimateSnapshot({ id, customer, title, notes, items, totalPkr }) {
  if (!id || !customer?.id) throw new Error('Select a registered homeowner.');
  return {
    userId: customer.id, designId: `admin-estimate-${id}`, title: title.trim(),
    type: 'Admin estimate', source: 'admin_instant_estimate', adminEstimateId: id,
    schemaVersion: 1, items: structuredClone(items), total: totalPkr, totalPkr,
    currency: 'PKR', notes: (notes || '').trim(), customerName: customer.name,
  };
}

export function customerEstimateDocumentId(id, uid) {
  return `${uid}_admin-estimate-${id}`;
}
