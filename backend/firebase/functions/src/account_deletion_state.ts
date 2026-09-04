type UserData = Record<string, unknown>;

function isPending(data: UserData): boolean {
  return String(data.accountStatus ?? "").trim().toLowerCase() === "pending_deletion";
}

function scheduledMillis(data: UserData): number | null {
  const value = data.accountDeletionScheduledFor;
  if (!value || typeof value !== "object" || !("toMillis" in value) ||
      typeof value.toMillis !== "function") return null;
  const millis: unknown = value.toMillis();
  return typeof millis === "number" && Number.isFinite(millis) ? millis : null;
}

export function accountDeletionLoginAction(
  data: UserData,
  nowMillis: number,
): "none" | "cancel" | "blocked" {
  // A claim is irreversible even if another writer changed accountStatus.
  if (data.accountDeletionProcessingAt != null) return "blocked";
  if (!isPending(data)) return "none";
  const scheduled = scheduledMillis(data);
  return scheduled !== null && Number.isFinite(nowMillis) && scheduled > nowMillis
    ? "cancel" : "blocked";
}

/** Evaluate inside the users/{uid} transaction, never on a scan snapshot. */
export function canClaimAccountDeletion(
  data: UserData | undefined,
  nowMillis: number,
): boolean {
  if (!data || !isPending(data)) return false;
  const scheduled = scheduledMillis(data);
  // Keep due claimed rows eligible so partial cleanup can resume on the next scan.
  return scheduled !== null && Number.isFinite(nowMillis) && scheduled <= nowMillis;
}
