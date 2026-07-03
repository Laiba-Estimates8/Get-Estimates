# Shared Firebase Migration Rules

Use this workflow for any shared Firebase contract change in GetEstimates.

## Scope

This applies to:

- Firestore collections and fields
- Firestore rules
- Firestore indexes
- Storage paths and rules
- root Firebase deploy config
- cross-app auth/session assumptions stored in Firebase-backed data

## Mandatory Workflow

1. Read the relevant docs in `backend/firebase/`.
2. Identify every affected app and collection or path.
3. Update the root deploy file first.
4. Update the corresponding `backend/firebase/` documentation in the same slice.
5. Sync every app mirror of the same artifact type.
6. Update repo-wide and affected app changelogs.
7. Verify no unrelated app behavior was changed accidentally.

## Forward-Only Rule

- never silently rewrite backend history
- document changes as new migration records
- if a contract is already in use, prefer forward-fix over hidden overwrite

## Required Migration Record Fields

Every migration record in `backend/firebase/migrations/` must include:

- problem being solved
- contract before and after
- collections and fields affected
- app consumers affected
- index changes
- rule changes
- seed or backfill needs
- rollout order
- verification commands
- rollback or forward-fix path

## Recommended Rollout Pattern

Use this sequence when a shared contract changes:

1. `Expand`
2. `Backfill`
3. `Dual-read` or `Dual-write` when needed
4. `Switch`
5. `Contract`

## Safety Rules

- do not remove an index because only one app stopped using it
- do not narrow shared rules without checking all app consumers
- do not add app-private fields to shared collections without documenting ownership and compatibility
- do not deploy shared rules or indexes from an app folder
- do not leave app mirrors out of sync with root

## Verification Checklist

- root docs and root deploy files agree
- app mirrors match root where they exist
- affected queries still have documented indexes
- affected rules still have documented access ownership
- changelog entry exists
