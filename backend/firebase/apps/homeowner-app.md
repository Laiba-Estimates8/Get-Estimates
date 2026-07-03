# Homeowner App Firebase Migration Rules

## App Role

`apps/homeowner-app` is a primary consumer of the shared customer-facing Firebase backend.

## Main Shared Collections Read

- `users`
- `categories`
- `products`
- `inspiration_gallery`
- `bid_projects`
- `responses`
- `vendor_chats/messages`
- `support_threads/messages`
- `saved_estimates`
- `notifications`
- fabricator-facing lookup collections where homeowner flows need vendor visibility

## Main Shared Collections Write

- `bid_projects`
- `support_threads/messages`
- `saved_estimates`
- homeowner-owned auth or request flows such as password reset and support attachments

## Mirror Files

- `apps/homeowner-app/firestore.rules`
- `apps/homeowner-app/firestore.indexes.json`
- `apps/homeowner-app/storage.rules`

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- `firebase_options.dart`
- Android/iOS Firebase bootstrap files
- app routing and repository code
- app-local Firebase initialization wrappers

## Files This App Must Never Treat As Local Authority

- app-local mirrored `firestore.rules`
- app-local mirrored `firestore.indexes.json`
- app-local mirrored `storage.rules`

Those are mirrors only. Root remains authoritative.

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Update the matching backend docs in `backend/firebase/`.
4. Sync the homeowner mirror files in the same slice.
5. Update `changelogs/homeowner/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not remove indexes because one homeowner query changed
- do not narrow shared rules without checking fabricator, admin, office, and website impact
- do not treat homeowner-only UI assumptions as permission to repurpose shared collections silently
