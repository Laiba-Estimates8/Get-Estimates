# Office Suite

Internal GetEstimates office operations app.

## Purpose

This app supports back-office workflows such as leads, attendance, reports, tickets, vendors, KPI tracking, and related internal operations.

## Architecture

When Flutter work is added or migrated here, follow:

- `E:\Get-Estimates\agent-rules-skills\architecture\ARCHITECTURE.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`

Target direction:

- feature-first folders
- clean architecture
- MVVM with `Bloc` or `Cubit`
- use cases
- repository contracts plus repository implementations
- data sources, models, mappers, and domain entities

## Shared Firebase Backend

This app uses the shared GetEstimates Firebase backend.

- Shared schema, security model, index catalog, compatibility tracking, and backend migration rules are documented at:
  - `E:\Get-Estimates\backend\firebase\README.md`
  - `E:\Get-Estimates\backend\firebase\apps\office_suite.md`
- App-local Firebase bootstrap and platform setup may stay inside this app.
- Shared collections, Firestore schema, rules, indexes, Storage rules, and cross-app backend contracts are governed from the repo root first.
- Shared Firestore rules, shared Firestore indexes, and shared Storage rules are now managed only at the repo root to avoid drift.
- If backend contract changes are needed from this app, go back to the repo root and edit the authoritative shared file there first:
  - `E:\Get-Estimates\firebase.json`
  - `E:\Get-Estimates\.firebaserc`
  - `E:\Get-Estimates\firestore.rules`
  - `E:\Get-Estimates\firestore.indexes.json`
  - `E:\Get-Estimates\storage.rules`
  - `E:\Get-Estimates\storage.cors.json`
- Keep the change scoped to the shared contract your slice actually needs and do not mix in unrelated rule behavior for other apps.
