export function designerListingOwner(data: Record<string, unknown>): string {
  const role = String(data.creatorRole ?? data.ownerRole ?? data.role ?? "").toLowerCase();
  if (!["architect", "designer"].includes(role) && data.type !== "architect_design") return "";
  return String(data.creatorUid ?? data.uid ?? data.createdBy ?? "").trim();
}

export function canDeleteDesignerListing(data: Record<string, unknown>, uid: string): boolean {
  return !!uid && data.uid === uid && designerListingOwner(data) === uid &&
    ["pending", "draft", "rejected", "approved", "submitted", "review", "deleted"].includes(String(data.status));
}
