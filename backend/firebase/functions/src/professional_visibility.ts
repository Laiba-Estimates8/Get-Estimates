export function isProfessionalAccountRestricted(value: unknown): boolean {
  return ["suspended", "disabled", "deleted", "pending_deletion", "rejected",
    "verification_rejected", "verification_required"].includes(String(value ?? "").trim().toLowerCase());
}

export function designerPublicStatus(
  user: Record<string, unknown>,
  verification: Record<string, unknown>,
): string {
  if (isProfessionalAccountRestricted(user.accountStatus)) return "restricted";
  return String(verification.status ?? verification.verificationStatus ??
    user.verificationStatus ?? "pending").trim().toLowerCase();
}
export interface ProjectionAuditOptions {
  dryRun?: boolean;
  onProjection?: (current: Record<string, unknown>, proposed: Record<string, unknown>) => void;
}
