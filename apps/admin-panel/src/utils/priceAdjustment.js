export function adjustNonNegativePrice(value, direction, mode, amount) {
  const currentNumber = Number(value);
  const amountNumber = Number(amount);
  const current = Number.isFinite(currentNumber) ? Math.max(0, currentNumber) : 0;
  const adjustment = Number.isFinite(amountNumber) ? Math.max(0, amountNumber) : 0;
  const signedAdjustment = direction === "decrease" ? -adjustment : adjustment;
  const next = mode === "percentage"
    ? current * (1 + signedAdjustment / 100)
    : current + signedAdjustment;
  return Math.max(0, Math.round((next + 1e-9) * 100) / 100);
}

export function adjustRowsByTotal(rows, { priceField, fallbackField }, adjustment) {
  const pricedRows = rows.map((row, index) => ({
    index,
    price: Math.max(0, Number(row[priceField] ?? row[fallbackField] ?? 0) || 0),
  }));
  const total = pricedRows.reduce((sum, item) => sum + item.price, 0);
  const adjustedTotal = adjustNonNegativePrice(
    total,
    adjustment.direction,
    adjustment.mode,
    adjustment.amount,
  );

  if (total === 0) {
    if (adjustedTotal === 0) return rows;
    const share = adjustedTotal / rows.length;
    return rows.map((row) => ({ ...row, [priceField]: Math.round(share * 100) / 100 }));
  }

  const scale = adjustedTotal / total;
  let allocated = 0;
  return rows.map((row, index) => {
    const item = pricedRows[index];
    const nextPrice = index === rows.length - 1
      ? Math.max(0, Math.round((adjustedTotal - allocated) * 100) / 100)
      : Math.max(0, Math.round(item.price * scale * 100) / 100);
    allocated += nextPrice;
    return { ...row, [priceField]: nextPrice };
  });
}
