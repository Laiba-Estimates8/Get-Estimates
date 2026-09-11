// Keep failed withdrawals visible when a bulk operation partially succeeds.
export function successfulWithdrawalIds(results) {
  return results.filter(result => result.status === 'fulfilled' && typeof result.value === 'string' && result.value.length > 0).map(result => result.value);
}
