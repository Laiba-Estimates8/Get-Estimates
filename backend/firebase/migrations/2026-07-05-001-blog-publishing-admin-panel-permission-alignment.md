# Blog Publishing Admin Panel Permission Alignment

## Date

2026-07-05

## Versions

- `schema_version`: `2026.07.05.1`
- `firestore_rules_version`: `2026.07.05.1`
- `firestore_indexes_version`: `2026.07.03.1`
- `storage_policy_version`: `2026.07.04.3`

## Summary

The shared Firebase contract now supports website blog publishing through `blog_posts`. Published posts can be read publicly by the website, while draft and write operations are limited to recognized admin-panel users.

## Reason

The admin Blog Manager page could be visible to valid admin-panel users, but Firestore denied the underlying `blog_posts` reads and writes when an account was represented by admin-panel profile flags rather than the narrower role strings.

## Contract Changes

- Added explicit shared rule coverage for `blog_posts/{postId}`.
- Kept public reads limited to documents with `status == "published"`.
- Added `isAdminPanelUserProfile()` compatibility for admin-panel accounts using `isAdmin`, `adminPanel`, `adminScope`, `portal`, or `adminPanelRole` fields.

## Affected Apps

- `apps/admin-panel`
- `apps/website`

## Deployment

Deploy the root Firestore rules from the repo root:

```powershell
firebase deploy --only firestore:rules --project get-estimates-pk
```
