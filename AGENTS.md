# GetEstimates Agent Rules

Treat this file as the repo entry point for every agent session in `E:\Get-Estimates`.

## Required Start

1. Read `agent-rules-skills/MASTER_RULES.md` before making changes.
2. Read `agent-rules-skills/getestimates-master-rules/references/change-log-rules.md` for any repo change.
3. Read `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md` before changing Flutter code under `apps/`.
4. Determine the affected app changelog folder before editing app code.
5. Update the affected day-wise changelog file before finishing the session, including plan mode, agent mode, and simple agent mode.
6. If the change is shared, repo-wide, or affects multiple apps indirectly, also update `changelogs/YYYY-MM-DD.md`.
7. If the change touches Firebase, Firestore, Storage, or Firebase project config inside `apps/`, step back out to the repo root and reconcile the shared Firebase files there too.
8. Treat Firebase schema, Firestore rules, Firestore indexes, Storage rules, and shared backend contracts as root-authoritative concerns; app-level copies are allowed only as mirrors that must be kept in sync.

## App Changelog Map

- `apps/homeowner-app` -> `changelogs/homeowner/`
- `apps/fabricator-app` -> `changelogs/fabricator/`
- `apps/admin-panel` -> `changelogs/adminpanel/`
- `apps/office_suite` -> `changelogs/office_suite/`
- `apps/website` -> `changelogs/website/`

## Non-Negotiables

- Keep changelogs professional, app-specific when applicable, and end-user first.
- Follow the Flutter migration direction: feature-based clean architecture, MVVM with Flutter BLoC or Cubit as the ViewModel layer, use cases, repository contracts plus implementations, and offline-first repositories.
- Keep Firebase, API, database, and storage calls out of widgets and screens.
- Treat the root Firebase files as the authoritative source of truth for shared Firebase schema, rules, indexes, and backend policy because the apps share one interconnected backend.
- Root-owned shared Firebase authority files include:
  - `firebase.json`
  - `.firebaserc`
  - `firestore.rules`
  - `firestore.indexes.json`
  - `storage.rules`
  - `storage.cors.json`
  - shared Firebase functions and shared backend docs under repo-root feature or docs folders
- App-local Firebase files are allowed only for platform or device bootstrap concerns such as:
  - `google-services.json`
  - `GoogleService-Info.plist`
  - `firebase_options.dart`
  - per-app Firebase initialization code
  - platform manifest and capability wiring
- App-level mirrored Firebase files are allowed when an app already carries them, but those mirrors must match the root shared file for that artifact type.
- If a change introduces, removes, renames, or repurposes shared collections, documents, indexes, rules, storage paths, or cross-app backend contracts, update the root shared Firebase files first, sync every mirrored app copy of the same artifact type, and then align only the affected app slices.
- When stepping back to root for Firebase changes, do not casually rewrite rules for unrelated apps; make the smallest shared-contract change needed and verify cross-app impact.
- Keep new or migrated Flutter work under `lib/features/` whenever the touched area can be moved safely.
- Follow `agent-rules-skills/architecture/ARCHITECTURE.md` plus the repo Flutter rules when changing Flutter structure or backend-connected feature ownership.
- Prefer incremental migration over broad rewrites unless the user explicitly requests a rewrite.
- If a requested change conflicts with these rules, call out the conflict before proceeding.
