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
- Treat the root Firebase files as the shared project source of truth. If app-level Firebase config or rules change, also review and update the root shared rules/config as needed.
- Keep new or migrated Flutter work under `lib/features/` whenever the touched area can be moved safely.
- Prefer incremental migration over broad rewrites unless the user explicitly requests a rewrite.
- If a requested change conflicts with these rules, call out the conflict before proceeding.
