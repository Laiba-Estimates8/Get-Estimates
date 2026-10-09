/** An HTTP 200 alone is not assignment/delivery evidence. */
export function providerAccepted(httpOk: boolean, value: unknown): boolean {
  if (!httpOk || !value || typeof value !== "object") return false;
  const result = value as Record<string, unknown>;
  if (result.error || result.success === false || result.status === false || result.status === 0 || result.status === "0") return false;
  return result.success === true || result.status === true || result.status === 1 || result.status === "1" || ["success", "sent", "accepted"].includes(String(result.status).toLowerCase());
}
