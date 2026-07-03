# Flutter Architecture Rules

## Target Architecture

All Flutter work in GetEstimates should move toward:

- Feature-based clean architecture
- MVVM presentation flow implemented with Flutter BLoC or Cubit
- Explicit use cases
- Repository contracts plus repository implementations
- Offline-first repositories and data sources
- Exact shared/core split where `core/` is technical infrastructure only and top-level `shared/` owns reusable UI, value objects, validators, enums, and app-level presentation helpers
- Shared Firebase schema governance from the repo root because all GetEstimates apps use one interconnected Firebase backend and root is authoritative

Use these rules for every app under `apps/`, including homeowner, fabricator, admin-panel, and future shared Flutter surfaces.

## Preferred Folder Structure

```text
lib/
├── main.dart
├── app.dart
├── bootstrap.dart
├── core/
│   ├── config/
│   ├── constants/
│   ├── network/
│   ├── database/
│   ├── storage/
│   ├── services/
│   ├── sync/
│   ├── errors/
│   ├── result/
│   ├── di/
│   ├── router/
│   ├── theme/
│   ├── localization/
│   └── utils/
├── shared/
│   ├── widgets/
│   ├── validators/
│   ├── value_objects/
│   ├── enums/
│   ├── models/
│   └── presentation/
├── features/
│   └── auth/
│       ├── data/
│       │   ├── datasources/
│       │   ├── models/
│       │   ├── mappers/
│       │   └── repositories/
│       ├── domain/
│       │   ├── entities/
│       │   ├── repositories/
│       │   └── usecases/
│       └── presentation/
│           ├── bloc/
│           ├── pages/
│           └── widgets/
```

Use this as the authoritative target for new Flutter work and for touched legacy areas when migration is practical.

## Layer Rules

### Presentation

- Keep screens, pages, and widgets focused on rendering, navigation, validation hints, and user interaction wiring.
- Put screen state and commands in a ViewModel layer implemented with Flutter BLoC or Cubit.
- Do not call Firebase, Firestore, Storage, REST clients, or shared preferences directly from widgets.
- Do not place business rules inside button handlers beyond simple input collection and dispatch.
- Keep presentation code inside `features/<feature>/presentation/`.
- Pages may provide blocs/cubits and react to state changes, but they must not own repository access or persistence orchestration.

### BLoC As MVVM

- Treat the UI pages and widgets as the `View`.
- Treat `Bloc` or `Cubit` classes as the `ViewModel`.
- Treat use cases, entities, and repository contracts as the business-facing `Model` side.
- Use `Bloc` for multi-event workflows, complex async orchestration, or state restoration flows.
- Use `Cubit` for simpler screens with straightforward commands and fewer event transitions.
- Keep events, states, and bloc classes together under `presentation/bloc/`.

### Domain

- Put business behavior in use cases with verb-based names such as `SubmitFabricatorVerificationUseCase`.
- Define repository contracts in the domain layer.
- Keep domain models framework-agnostic when possible.
- Keep domain code pure Dart: no Flutter, Firebase, Firestore, Dio, database, or BLoC imports.
- Do not import Firebase or UI packages into use cases.
- Keep domain code inside `features/<feature>/domain/`.

### Data

- Implement repository contracts in the data layer.
- Isolate remote sources, local cache sources, DTOs, and mappers.
- Keep Firebase-specific code in data sources or repository implementations, never in presentation or domain.
- Convert raw Firestore and API payloads into typed models before they reach view models.
- Keep repository implementations under `features/<feature>/data/repositories/`.
- Keep remote and local access in `features/<feature>/data/datasources/`.
- Default repository strategy is offline-first where feasible: read local first, refresh remote into local, and expose domain entities upward.

## Shared Firebase Standard For GetEstimates

- All GetEstimates apps under `apps/` share one Firebase backend and must be treated as clients of the same cross-app schema.
- Shared Firebase schema, security rules, indexes, Storage path policy, and project-level deploy config are owned at the repo root, not inside an individual app.
- Root is authoritative for shared backend contracts:
  - root schema documentation
  - root Firestore rules
  - root Firestore indexes
  - root Storage rules
  - root Firebase deploy config
- The root shared Firebase authority files are:
  - `firebase.json`
  - `.firebaserc`
  - `firestore.rules`
  - `firestore.indexes.json`
  - `storage.rules`
  - `storage.cors.json`
  - repo-root shared functions and shared backend docs when applicable
- App folders may keep only app-specific Firebase bootstrap or device/platform files such as:
  - `firebase_options.dart`
  - `google-services.json`
  - `GoogleService-Info.plist`
  - per-app Firebase initialization wrappers
  - manifest, entitlement, SHA, package-name, bundle-id, and device capability wiring
- App folders may also keep mirrored copies of shared backend artifacts when an app already uses them for local deploy or tooling flow.
- Mirrored app files must match the root shared file for that artifact type.
- Mirrored app files are not separate authorities for:
  - schema definitions
  - collection contracts
  - access rules
  - index requirements
  - storage policy
- If a Flutter change adds or changes:
  - collection names
  - field semantics
  - document ownership rules
  - query/index requirements
  - storage path rules
  - cross-app auth or role expectations
  then update the root shared Firebase source of truth first, sync every mirrored app copy of the same artifact type, and update the shared backend documentation in the same slice.
- Do not let one app silently invent a Firebase schema other apps cannot discover.
- Shared backend knowledge must live at repo root so homeowner, fabricator, admin-panel, office-suite, and website all inherit the same contract.
- The readable shared backend contract, schema versioning, migration records, and per-app backend rules should live under `backend/firebase/`, while the root deploy files remain the operational Firebase authority.
- When editing root backend contracts from one app lane, make only the minimal shared change needed and do not mix in unrelated rule behavior for other apps unless the contract truly requires it.
- If mirrored app copies exist, verify they stay aligned before closing the slice.

## Flutter + Firebase Ownership Rules

- Follow `agent-rules-skills/architecture/ARCHITECTURE.md` as the clean Flutter standard for folder ownership, feature layering, use cases, repositories, DTOs, entities, and MVVM via BLoC or Cubit.
- For GetEstimates, combine that Flutter structure with root-owned Firebase governance:
  - Flutter app structure lives inside each app under `lib/`
  - shared backend structure lives at repo root
  - feature repositories and data sources may differ by app, but they must all target the same documented shared Firebase schema
- When a feature is cross-app by nature, document the backend contract from the root perspective first, then implement app-specific presentation and repository slices in the relevant apps.

### Core

- `core/` is for technical foundation only: config, router, DI, storage, services, sync, errors, network, theme, localization, and utilities.
- `core/` must not contain feature business logic such as auth orchestration, bid flow rules, gallery queries, estimate state, or feature repositories.
- If code names a business area such as auth, profile, bids, estimates, messaging, or notifications, it should live under `features/`, not `core/`.

### Shared

- `shared/` is for reusable app-level UI, validators, enums, value objects, pagination models, and app-level presentation helpers.
- `shared/` may be used by multiple features but must not depend on any feature package.
- Keep feature-specific widgets out of `shared/`; they belong in `features/<feature>/presentation/widgets/`.

## BLoC And MVVM Rules

- Each meaningful screen or feature flow should have a dedicated Bloc or Cubit.
- Blocs and Cubits may coordinate multiple use cases, but they should not contain raw Firebase queries.
- UI should observe states and render loading, success, empty, offline, pending-sync, and error states explicitly.
- Navigation decisions should be driven by states or orchestrated bloc commands, not scattered conditionals across multiple widgets.
- Keep one feature's states local to that feature unless there is a clear cross-feature orchestration reason.

## Use Case Rules

- Create one use case per business action or query that matters to the product.
- Prefer focused inputs and outputs over large mutable parameter bags.
- Keep use cases composable so a complex flow can orchestrate several smaller actions.
- Name use cases with clear verbs: `SignInWithPhonePasswordUseCase`, `LoadPendingVerificationStatusUseCase`, `SyncBidProjectsUseCase`.
- Inject repository abstractions into use cases rather than concrete repository implementations.

## Offline-First Rules

- Treat the local cache as a first-class data source, not a fallback after network failure.
- Prefer cached read plus background refresh over network-only reads where the journey must remain usable offline or on weak networks.
- Persist critical session and recovery state such as pending auth steps, last-known profile, and sync markers.
- Queue retryable writes when feasible and expose pending sync state to the UI.
- When true offline support is not yet possible, code the repository so local caching can be added without rewriting the screen layer.
- Repositories should decide when to serve cache, remote data, or a merged result.

## Folder Direction

- For new or heavily refactored work, prefer feature-first folders:
  `lib/features/<feature>/presentation`
  `lib/features/<feature>/domain`
  `lib/features/<feature>/data`
- Reserve `lib/core/` for cross-feature technical concerns only.
- Use top-level `lib/shared/` for reusable app-level widgets, value objects, and validators.
- Keep `lib/app.dart`, `lib/main.dart`, and `lib/bootstrap.dart` as the app entry surface.
- Top-level `lib/data/` and monolithic `lib/presentation/` are legacy and should be removed as touched code is migrated.
- Existing legacy folders may remain temporarily, but touched code should move toward the target structure and not grow the legacy areas.

## Migration Rules

- Migrate in slices, not in big-bang rewrites.
- When touching a legacy screen, first move inline business logic into a Bloc or Cubit.
- Next extract reusable business actions into use cases.
- Then move Firebase and storage access behind repository contracts, repository implementations, and data sources.
- If practical, move the touched area under `lib/features/<feature>/...` instead of leaving new logic in legacy top-level folders.
- Prefer BLoC migration for touched flows when the change is already substantial enough to justify it.
- Add mappers and local persistence only as the feature path needs them; do not rewrite unrelated code.
- For offline-first flows, prefer: local read -> UI render -> remote refresh -> local update -> UI refresh.
- Temporary compatibility adapters are allowed only to keep the app runnable during migration and should be removed once the feature cutover completes.

## Definition Of Done For New Flutter Work

1. UI calls a Bloc or Cubit, not Firebase directly.
2. Bloc or Cubit depends on use case(s), not concrete remote code.
3. Repository contract exists for non-trivial business data access.
4. Repository implementation owns remote and local coordination.
5. Offline, recovery, and pending-sync states are considered explicitly.
6. Typed DTOs/models and mappers isolate raw remote/local payloads from presentation state.
7. The touched area moves toward the exact `core/` + `shared/` + `features/` pattern when practical.
8. The daily changelog explains the end-user impact.
