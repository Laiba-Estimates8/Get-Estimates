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
