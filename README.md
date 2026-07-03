# GetEstimates Monorepo

Shared monorepo for the GetEstimates product family:

- `apps/homeowner-app`
- `apps/fabricator-app`
- `apps/admin-panel`
- `apps/office_suite`
- `apps/website`
- shared backend and infrastructure folders at repo root

## Architecture Direction

Flutter apps in this repo follow the clean architecture standard in [agent-rules-skills/architecture/ARCHITECTURE.md](/E:/Get-Estimates/agent-rules-skills/architecture/ARCHITECTURE.md) and the repo Flutter rules in [flutter-architecture-rules.md](/E:/Get-Estimates/agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md).

Default direction:

- feature-first modules
- clean architecture
- MVVM with `Bloc` or `Cubit`
- use cases for business actions
- repository contracts plus repository implementations
- data sources, DTOs, mappers, and domain entities
- offline-first data access where practical

## Shared Firebase Ownership

All GetEstimates apps use one interconnected Firebase backend. Because of that, Firebase schema and security ownership is designed and governed from the repo root.
Root is authoritative.

Canonical backend documentation, schema versioning, migration workflow, and per-app backend change rules now live in:

- [backend/firebase/README.md](/E:/Get-Estimates/backend/firebase/README.md)

### Root Source Of Truth

These files are the shared authority for backend behavior across apps:

- [firebase.json](/E:/Get-Estimates/firebase.json)
- [.firebaserc](/E:/Get-Estimates/.firebaserc)
- [firestore.rules](/E:/Get-Estimates/firestore.rules)
- [firestore.indexes.json](/E:/Get-Estimates/firestore.indexes.json)
- [storage.rules](/E:/Get-Estimates/storage.rules)
- [storage.cors.json](/E:/Get-Estimates/storage.cors.json)
- repo-root Firebase functions and shared backend docs when applicable

App-level copies are allowed when an app already carries them, but they are mirrors, not separate authorities.

If a change affects:

- collection or document structure
- field meaning
- user-role access
- query/index requirements
- storage path policy
- shared auth/session expectations
- cross-app flows

the change must be reconciled from the repo root so every app inherits the same backend contract.

## What Stays Inside An App

App folders may keep Firebase files that are strictly app-specific bootstrap or platform wiring:

- `firebase_options.dart`
- `google-services.json`
- `GoogleService-Info.plist`
- package-name or bundle-id specific setup
- Android/iOS/web Firebase startup code
- device capabilities, entitlements, manifests, and signing-related Firebase wiring

Those files configure how one app connects to Firebase. They do not own shared schema, shared rules, shared indexes, or shared backend policy.

## App-Level Mirrors

Some apps already keep mirrored copies of shared backend artifacts such as:

- `firestore.rules`
- `firestore.indexes.json`
- `storage.rules`

When those mirrors exist:

- update root first
- sync the mirrored app copies in the same slice
- do not let one app mirror drift from the root contract
- do not treat one app mirror as permission to change unrelated app behavior

See [docs/firebase-governance.md](/E:/Get-Estimates/docs/firebase-governance.md) for the mirror matrix.
See [backend/firebase/README.md](/E:/Get-Estimates/backend/firebase/README.md) for the shared schema, storage contract, security model, index catalog, compatibility matrix, and per-app migration rules.

## Working Rule

When you touch Firebase-backed code inside an app:

1. Update the feature code inside the app using clean architecture boundaries.
2. Step back to repo root and review whether the shared backend contract changed.
3. If the contract changed, edit the root authoritative file first.
4. Sync every app-level mirror of the same artifact type in the same slice.
5. Make only the shared-contract change required for your slice and avoid unrelated rule changes for other apps.
6. Update the relevant changelog entry before finishing.

## App Notes

- [apps/homeowner-app/README.md](/E:/Get-Estimates/apps/homeowner-app/README.md)
- [apps/fabricator-app/README.md](/E:/Get-Estimates/apps/fabricator-app/README.md)
- [apps/admin-panel/README.md](/E:/Get-Estimates/apps/admin-panel/README.md)
- [apps/office_suite/README.md](/E:/Get-Estimates/apps/office_suite/README.md)
- [apps/website/README.md](/E:/Get-Estimates/apps/website/README.md)
