# Fabricator App Firebase Migration Rules

## App Role

`apps/fabricator-app` is a primary consumer of the shared vendor-facing Firebase backend.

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
- `fabricators`
- `fabricators_verification`

## Main Shared Collections Write

- `responses`
- `vendor_chats/messages`
- `support_threads/messages`
- `saved_estimates`
- `fabricators`
- `fabricators_verification`

## Mirror Files

- `apps/fabricator-app/firestore.rules`
- `apps/fabricator-app/firestore.indexes.json`
- `apps/fabricator-app/storage.rules`

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- `firebase_options.dart`
- Android/iOS Firebase bootstrap files
- guest/auth routing logic
- feature repositories and data sources

## Files This App Must Never Treat As Local Authority

- app-local mirrored `firestore.rules`
- app-local mirrored `firestore.indexes.json`
- app-local mirrored `storage.rules`

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Update the matching backend docs in `backend/firebase/`.
4. Sync the fabricator mirror files in the same slice.
5. Update `changelogs/fabricator/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not break homeowner visibility or admin oversight on shared bid collections
- do not narrow verification or notification rules without checking admin and office flows
- do not add fabricator-private fields to shared collections without documenting compatibility
