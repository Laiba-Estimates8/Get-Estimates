# Firebase Shared Rules Workflow

Use this workflow whenever a task touches Firebase config, Firestore access, Storage access, or project-level deployment settings in `E:\Get-Estimates`.

## Source Of Truth

- The shared Firebase project is `get-estimates-pk` unless the repo explicitly documents a different production project.
- The root `firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json`, and `storage.rules` are the deployment authority for shared Firebase assets.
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

## Validation

- Validate Firebase config and rules from the repo root.
- Confirm app-local rule copies still match the root shared rules if those copies are kept.
- Do not deploy from an app folder when the change affects shared project-level rules.

## Deployment Direction

- Deploy shared Firestore and Storage rules from the repo root Firebase configuration.
- If a task only changes one app but uses shared Firebase data, still review the root rules before finishing.
