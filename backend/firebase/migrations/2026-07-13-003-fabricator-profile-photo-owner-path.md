# 2026-07-13-003 - Fabricator Profile Photo Owner Path

## Summary

Add a shared owner-managed Storage path for Fabricator profile photos so the Fabricator app can support full-screen profile-photo preview plus real photo upload/update from Edit Profile.

## Shared Contract

- Storage path: `fabricators/profile_photos/{uid}/{fileName}`
- Intended file shape: single current avatar file per owner, typically `avatar.<ext>`
- Read access: owner or signed-in operational managers
- Write/delete access: owner or signed-in operational managers
- Upload guard: `image/*`, max `10 MB`

## Why

- the Fabricator profile flow needs a real backend-owned photo path instead of a bundled placeholder image
- owner-managed photo updates should not require admin/support intervention

## Required Repo Updates

1. Update root `storage.rules`
2. Update `backend/firebase/storage_schema.md`
3. Update `backend/firebase/schema_changelog.md`
4. Update `backend/firebase/compatibility_matrix.md`
5. Update affected changelogs
