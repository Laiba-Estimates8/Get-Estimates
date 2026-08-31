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
8. Treat Firebase schema, Firestore rules, Firestore indexes, Storage rules, and shared backend contracts as root-authoritative concerns; shared rules, indexes, and storage policy must not be duplicated under app folders.

## Codebase Memory Discovery

The repository is indexed in Codebase Memory as `C-Users-laiba-OneDrive-Desktop-Get-Estimates`. MCP-capable agents must use the configured `codebase-memory-mcp` server for structural exploration before broad file-by-file scanning.

Read `codebase-memory.registry.json` before any multi-repository task. It is the machine-readable authority for available GitHub project IDs, graph totals, local artifact paths, coverage counts, and Firebase deployment state.

1. Call `list_projects` and select the exact Get Estimates project above.
2. Call `index_status` before relying on graph results.
3. Use `search_graph`, `trace_path`, `get_architecture`, and `get_code_snippet` for structure, callers, dependencies, and source context.
4. Call `check_index_coverage` for every material path before making exhaustive or absence claims; use targeted source search for any reported coverage gap.
5. Use `detect_changes` before finishing changes that may affect dependent symbols.

The protected Firebase graph site is a browser visualization snapshot. AI tool access uses the local MCP server and its current local graph; never commit the private hosted-viewer access key.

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
- App-level Firebase files are allowed only for platform bootstrap, device wiring, environment setup, or app-specific deployment shape.
- If a change introduces, removes, renames, or repurposes shared collections, documents, indexes, rules, storage paths, or cross-app backend contracts, update the root shared Firebase files first and then align only the affected app slices and docs.
- When stepping back to root for Firebase changes, do not casually rewrite rules for unrelated apps; make the smallest shared-contract change needed and verify cross-app impact.
- Keep new or migrated Flutter work under `lib/features/` whenever the touched area can be moved safely.
- Follow `agent-rules-skills/architecture/ARCHITECTURE.md` plus the repo Flutter rules when changing Flutter structure or backend-connected feature ownership.
- Prefer incremental migration over broad rewrites unless the user explicitly requests a rewrite.
- If a requested change conflicts with these rules, call out the conflict before proceeding.
