export function designerProfessionLabel(value: unknown): string {
  const role = String(value ?? "").trim().toLowerCase().replace(/_/g, " ");
  if (role === "architect") return "Architect";
  if (role === "interior designer" || role === "interiordesigner") return "Interior Designer";
  return "Designer";
}

export function isProfessionalAccountRestricted(value: unknown): boolean {
  return ["suspended", "disabled", "deleted", "pending_deletion", "rejected",
    "verification_rejected", "verification_required"].includes(String(value ?? "").trim().toLowerCase());
}

export function designerPublicStatus(
  user: Record<string, unknown>,
  verification: Record<string, unknown>,
): string {
  if (isProfessionalAccountRestricted(user.accountStatus)) return "restricted";
  if (!hasProfessionalRole(user, ["architect", "designer"])) return "restricted";
  return String(verification.status ?? verification.verificationStatus ?? "pending").trim().toLowerCase();
}

export function hasProfessionalRole(user: Record<string, unknown>, allowed: string[]): boolean {
  return [user.role, ...(Array.isArray(user.roles) ? user.roles : [])]
    .some((value) => allowed.includes(String(value ?? "").trim().toLowerCase()));
}

export function fabricatorPublicEnabled(user: Record<string, unknown>, verification: Record<string, unknown>): boolean {
  return hasProfessionalRole(user, ["fabricator"]) &&
    !isProfessionalAccountRestricted(user.accountStatus) &&
    String(verification.status ?? verification.verificationStatus ?? "").trim().toLowerCase() === "approved";
}
export interface ProjectionAuditOptions {
  dryRun?: boolean;
  onProjection?: (current: Record<string, unknown>, proposed: Record<string, unknown>) => void;
}

export function designerPublicIdentity(user: Record<string, unknown>): Record<string, unknown> {
  const workspace = user.architectWorkspace && typeof user.architectWorkspace === "object" ?
    user.architectWorkspace as Record<string, unknown> : {};
  const first = (...values: unknown[]): string =>
    values.filter((value): value is string => typeof value === "string")
      .map((value) => value.trim()).find(Boolean) ?? "";
  const profileName = [user.fullName, user.name, workspace.profileName]
    .filter((value): value is string => typeof value === "string")
    .map((value) => value.trim())
    .find((value) => value.length > 0 && !/^\+?[\d\s()-]{7,}$/.test(value)) ?? "";
  const profileLocation = first(user.city, workspace.profileLocation);
  return {
    profileName,
    profileLocation,
    profileBio: first(user.about, workspace.profileBio),
    profileComplete: profileName.length > 0 && profileLocation.length > 0,
  };
}
