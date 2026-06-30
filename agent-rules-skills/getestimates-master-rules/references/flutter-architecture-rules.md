# Flutter Architecture Rules

## Target Architecture

All Flutter work in GetEstimates should move toward:

- Feature-based clean architecture
- MVVM presentation flow implemented with Flutter BLoC or Cubit
- Explicit use cases
- Repository contracts plus repository implementations
- Offline-first repositories and data sources

Use these rules for every app under `apps/`, including homeowner, fabricator, admin-panel, and future shared Flutter surfaces.

## Preferred Folder Structure

```text
lib/
├── core/
│   ├── network/
│   └── error/
├── features/
│   └── auth/
│       ├── data/
│       │   ├── datasources/
│       │   ├── models/
│       │   └── repositories/
│       ├── domain/
│       │   ├── entities/
│       │   ├── repositories/
│       │   └── usecases/
│       └── presentation/
│           ├── bloc/
│           └── pages/
└── main.dart
```

Use this as the default target for new features and for touched legacy areas when migration is practical.

## Layer Rules

### Presentation

- Keep screens, pages, and widgets focused on rendering, navigation, validation hints, and user interaction wiring.
- Put screen state and commands in a ViewModel layer implemented with Flutter BLoC or Cubit.
- Do not call Firebase, Firestore, Storage, REST clients, or shared preferences directly from widgets.
- Do not place business rules inside button handlers beyond simple input collection and dispatch.
- Keep presentation code inside `features/<feature>/presentation/`.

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
- Do not import Firebase or UI packages into use cases.
- Keep domain code inside `features/<feature>/domain/`.

### Data

- Implement repository contracts in the data layer.
- Isolate remote sources, local cache sources, DTOs, and mappers.
- Keep Firebase-specific code in data sources or repository implementations, never in presentation or domain.
- Convert raw Firestore and API payloads into typed models before they reach view models.
- Keep repository implementations under `features/<feature>/data/repositories/`.
- Keep remote and local access in `features/<feature>/data/datasources/`.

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
- Reserve `lib/core/` for cross-feature concerns only.
- Keep `lib/app/` for bootstrap, routing, and composition-root concerns.
- Existing legacy folders such as top-level `presentation/`, `data/`, and `core/` may remain temporarily, but touched code should move toward the target structure.

## Migration Rules

- Migrate in slices, not in big-bang rewrites.
- When touching a legacy screen, first move inline business logic into a Bloc or Cubit.
- Next extract reusable business actions into use cases.
- Then move Firebase and storage access behind repository contracts, repository implementations, and data sources.
- If practical, move the touched area under `lib/features/<feature>/...` instead of leaving new logic in legacy top-level folders.
- Prefer BLoC migration for touched flows when the change is already substantial enough to justify it.
- Add mappers and local persistence only as the feature path needs them; do not rewrite unrelated code.

## Definition Of Done For New Flutter Work

1. UI calls a Bloc or Cubit, not Firebase directly.
2. Bloc or Cubit depends on use case(s), not concrete remote code.
3. Repository contract exists for non-trivial business data access.
4. Repository implementation owns remote and local coordination.
5. Offline, recovery, and pending-sync states are considered explicitly.
6. The touched area moves toward `lib/features/<feature>/...` when practical.
7. The daily changelog explains the end-user impact.
