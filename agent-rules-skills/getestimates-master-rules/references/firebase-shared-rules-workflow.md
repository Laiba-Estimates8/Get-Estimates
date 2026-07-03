# Firebase Shared Rules Workflow

Use this workflow whenever a task touches Firebase config, Firestore access, Storage access, or project-level deployment settings in `E:\Get-Estimates`.

## Source Of Truth

- The shared Firebase project is `get-estimates-pk` unless the repo explicitly documents a different production project.
- The root `firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json`, and `storage.rules` are the deployment authority for shared Firebase assets.
- The readable schema, versioning, migration records, compatibility matrix, and per-app backend change rules live under `E:\Get-Estimates\backend\firebase\`.
- App-local Firebase config files under `apps/` may help local development, but they do not replace the root shared rules review.

## Required Workflow

1. Step back out of `apps/` and inspect the root Firebase files before editing app-local Firebase files.
2. Compare the app code paths you changed against the root `firestore.rules` and `storage.rules`.
3. If an app-local `firestore.rules` or Firebase config file is touched, reconcile it with the root shared configuration in the same session.
4. Prefer one combined shared ruleset at the repo root over app-specific rule drift.
5. Update the repo-wide changelog whenever shared Firebase rules, indexes, storage rules, or project config change.

## Firestore Review Checklist

- Identify every collection and subcollection touched by the changed code.
- Confirm each collection has explicit root-level rule coverage or an intentional parent rule.
- Use least-privilege permissions based on the actual caller roles and operations.
- Recheck cross-app impact because homeowner, fabricator, admin, office suite, and website all share the same Firestore project.

## Root Index Management Rules

- Treat the root `firestore.indexes.json` file as the only deployable source of truth for Firestore indexes.
- Do not manage Firestore indexes separately inside individual app folders as if they were independent Firebase projects.
- When an app-local `firestore.indexes.json` copy exists, keep it mirrored to the root file in the same session after root changes.
- Before adding or removing an index, check all five connected app surfaces for impact:
  - `apps/homeowner-app`
  - `apps/fabricator-app`
  - `apps/admin-panel`
  - `apps/office_suite`
  - `apps/website`
- Add indexes only for real shared query shapes that exist in code or are required by the live Firebase error link.
- Prefer fixing an invalid query shape in code before adding a broad new index.
- Deploy Firestore indexes only from the repo root so the published project state matches the root file committed in git.
- If an index change is shared or cross-app, update the repo-wide changelog entry for that session.

## Root Commands

Run these from `E:\Get-Estimates`:

```powershell
# Deploy only Firestore rules
firebase deploy --only firestore:rules --project get-estimates-pk

# Deploy only Firestore indexes
firebase deploy --only firestore:indexes --project get-estimates-pk

# Deploy both Firestore rules and indexes together
firebase deploy --only firestore:rules,firestore:indexes --project get-estimates-pk

# Pull the currently published Firestore indexes into the root source-of-truth file
firebase firestore:indexes > firestore.indexes.json
```

## Index Change Workflow

1. Reproduce or inspect the failing query.
2. Confirm whether the fix should be a query-shape change or a new index.
3. Update the root `firestore.indexes.json`.
4. Mirror the root index file back into any app-local copy kept for local context.
5. Deploy from the repo root with the Firestore indexes command.
6. Re-test the affected flow in every app role or app surface touched by that collection.

## Validation

- Validate Firebase config and rules from the repo root.
- Confirm app-local rule copies still match the root shared rules if those copies are kept.
- Confirm app-local index copies still match the root shared `firestore.indexes.json` if those copies are kept.
- Do not deploy from an app folder when the change affects shared project-level rules.

## Deployment Direction

- Deploy shared Firestore and Storage rules from the repo root Firebase configuration.
- If a task only changes one app but uses shared Firebase data, still review the root rules before finishing.
