# 2026-07-09-001 - Notification Read-State Owner Update Alignment

## Summary

Aligned the shared `notifications/{notificationId}` and `saved_estimates/{docId}` Firestore contracts so homeowner-owned notification and estimate writes can succeed directly under owner-based permissions.

## Why

- live homeowner logs showed `markAllRead` failing with `PERMISSION_DENIED` on `notifications/{id}`
- live homeowner logs also showed `saveEstimate` failing with `PERMISSION_DENIED` on `saved_estimates/{docId}`
- the narrower owner-update refinement was still not matching the live runtime document shapes reliably
- direct owner-write access is the smallest practical fix that matches how the homeowner app already writes both collections

## Shared Contract Changes

- added a shared `notificationOwnedByCaller(data)` helper that recognizes both `targetUserId` and legacy `userId`
- kept the shared `savedEstimateOwnedByCaller(data)` helper for `saved_estimates`
- added direct owner `write` access on `notifications/{notificationId}`
- added direct owner `write` access on `saved_estimates/{docId}`

## Affected Paths

- `firestore.rules`
- `backend/firebase/firestore_schema.md`
- `backend/firebase/schema_changelog.md`

## App Impact

- homeowner app notification `mark as read` and `mark all as read` flows should now be permitted for the signed-in owner
- homeowner app saved-estimate cloud writes should now be permitted for the signed-in owner
- any app using these shared collections keeps read access unchanged and now has a simpler owner-write contract

## Verification Plan

- deploy root Firestore rules
- re-test homeowner notifications on emulator or device
- confirm the earlier `repository_write_error` for `markAllRead` no longer appears in logs
