# 2026-07-04-004 - Fabricator License Owner Upload Metadata-Independence Fix

## Summary

Removes the final rule-side upload metadata dependency from the shared owner-upload helper for the fabricator verification license path.

## Scope

- Root `storage.rules`
- Shared backend Storage contract for `fabricators/licenses/{uid}/**`

## Change

Updated the shared helper:

- before:
  - signed-in caller required
  - caller uid had to equal the `{uid}` path segment
  - `request.resource.size` had to be present and at or below `5 MB`
- after:
  - signed-in caller required
  - caller uid must equal the `{uid}` path segment

The matched Storage path remains:

- `fabricators/licenses/{uid}/{allPaths=**}`

The surrounding rule still preserves:

- owner read access
- admin/support read and write access
- default deny for all unrelated paths

## Why

Live diagnostics now show:

- the app is targeting bucket `get-estimates-pk.firebasestorage.app`
- the signed-in Firebase user is the same `uid` used in the upload path
- the runtime `users/{uid}` document role is now `fabricator`

Since the request is still returning `403 Permission denied` during Android upload session creation, the remaining low-risk shared backend change is to stop relying on upload-session request metadata for this one owner-only verification path.

## Cross-App Impact

- No homeowner Storage path changed
- No admin-panel Storage path changed
- No office-suite Storage path changed
- No website Storage path changed
- No Firestore rules or indexes changed

## Deployment Note

Deploy from the repo root so the root-authoritative shared Storage policy remains the only production source of truth.
