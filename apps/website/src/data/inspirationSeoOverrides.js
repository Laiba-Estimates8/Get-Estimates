const INSPIRATION_DESCRIPTION_OVERRIDES = {
  "1nt70QyJCvqkGenKvPf8":
    "Golden Ribbed Toilet is a refined bathroom concept built around warm metallic detailing, vertical ribbed textures and a clean contemporary silhouette. The design works best as a statement feature in a modern powder room or luxury bathroom, paired with neutral stone, soft lighting and restrained accessories. Before requesting an estimate, confirm the available floor space, plumbing points, drainage position, wall finish and preferred fixture specifications. A fabricator or bathroom specialist can then assess suitable materials, installation requirements, maintenance needs and locally available alternatives while preserving the elegant gold-accented look.",
};

export function getInspirationDescriptionOverride(itemId = "") {
  return INSPIRATION_DESCRIPTION_OVERRIDES[itemId?.toString().trim()] ?? "";
}
