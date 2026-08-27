# Designer Canonical Identity Owner Mirror

## Purpose

Make the shared Designer profile-completion flow write the same canonical
identity fields used by Fabricator accounts while preserving compatibility
with existing Designer workspace readers.

## Contract

- Canonical identity remains on `users/{uid}`:
  - `fullName`
  - `name`
  - `city`
- The authenticated owner may update those existing owner-profile fields.
- A caller whose existing shared user record contains the internal
  `architect` role may additionally mirror only these legacy workspace keys:
  - `architectWorkspace.profileName`
  - `architectWorkspace.profileLocation`
  - `architectWorkspace.profileRole`
  - `architectWorkspace.updatedAt`
- The client cannot use this flow to write `role`, `roles`, `selectedRole`, or
  any unrelated `architectWorkspace` field.

## Compatibility

New profile surfaces read canonical identity first. Existing workspace screens
may continue reading the legacy map as a fallback until that feature is fully
migrated. No collection rename, data backfill, composite index, or Storage rule
change is required.

## Verification

- Verify a Designer owner can save name and city.
- Verify the same operation mirrors the four permitted workspace keys.
- Verify a non-Designer owner cannot create the legacy Designer mirror.
- Verify an owner cannot add roles or mutate portfolio/project data through
  the identity update.
