export function isCatalogWithdrawn(data) {
  return Boolean(data?.deletedAt) || String(data?.status ?? "").trim().toLowerCase() === "deleted";
}

export function successfulWithdrawalIds(results) {
  return results
    .filter((result) => result.status === "fulfilled" && typeof result.value === "string" && result.value.length > 0)
    .map((result) => result.value);
}
