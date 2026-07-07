# Homeowner Clean Architecture Migration Checklist

Last updated: 2026-07-07

This checklist tracks the homeowner app migration against
`agent-rules-skills/architecture/ARCHITECTURE.md`.

## Current Completion

Overall architecture completion: **85%**

Score basis: 17 of 20 migration gates are currently green.

Legacy deletion completion: **100%**

Strict architecture completion: **85%**

The homeowner app is analyzer-clean and the major legacy migration is complete.
The remaining work is final architecture hardening, not legacy-folder deletion.

## Current Verification Snapshot

Commands run on 2026-07-07:

```powershell
rg -n "package:app/(presentation|data|screens|core/auth|core/home_owner)/" apps/homeowner-app/lib apps/homeowner-app/test
rg -n "package:app/features/" apps/homeowner-app/lib/core
rg -n "package:app/features/" apps/homeowner-app/lib/shared
rg -n "package:app/(data|presentation|screens)/" apps/homeowner-app/lib/app/router/app_router.dart
rg -n "package:app/(features/.*/data|features/.*/presentation|core/)|package:flutter|cloud_firestore|firebase_|flutter_bloc|bloc/" apps/homeowner-app/lib/features -g "domain/**/*.dart" -g "application/**/*.dart"
rg -n "package:app/features/.*/presentation" apps/homeowner-app/lib/features -g "data/**/*.dart"
rg -n "package:app/(core/network|core/persistence|core/sync|core/services|core/storage|core/images)" apps/homeowner-app/lib/features -g "presentation/**/*.dart"
flutter analyze
```

Results:

- Legacy folder import search: passed
- Router legacy import search: passed
- `core/** -> features/**` search: passed
- Domain/application dependency search: passed
- Data-to-presentation dependency search: passed
- Presentation-to-core-infrastructure spot check: passed
- `flutter analyze`: passed with `No issues found!`
- `shared/** -> features/**` search: failed with one known hit:
  `apps/homeowner-app/lib/shared/models/home_owner_category_map.dart`

Additional architecture review notes:

- `apps/homeowner-app/lib/app/notifications/homeowner_notification_navigation.dart`
  currently performs Firebase reads from `app/**`
- `apps/homeowner-app/lib/app/startup/splash_page.dart` reads FirebaseAuth
  during startup
- `apps/homeowner-app/lib/shared/data/inspiration/active_inspiration_firestore_source.dart`
  performs Firestore reads from `shared/**`
- These direct backend calls are analyzer-clean, but should be reviewed against
  the strict `ARCHITECTURE.md` ownership rule that backend access belongs in
  feature data sources or technical infrastructure, not app UI/setup helpers or
  shared domain/UI helpers

## Gate Checklist

### Legacy Folder And Import Gates

- [x] `lib/presentation/` deleted
- [x] `lib/data/` deleted
- [x] `lib/screens/` deleted
- [x] `lib/core/auth/` deleted
- [x] `lib/core/home_owner/` deleted
- [x] Zero live imports from `package:app/presentation/`
- [x] Zero live imports from `package:app/data/`
- [x] Zero live imports from `package:app/screens/`
- [x] Zero live imports from `package:app/core/auth/`
- [x] Zero live imports from `package:app/core/home_owner/`

### App, Core, Shared Boundary Gates

- [x] Router no longer imports legacy `presentation/pages/**` or `screens/**`
- [x] `core/**` has zero imports from `features/**`
- [x] `core/auth` and `core/home_owner` no longer own feature business logic
- [ ] `shared/**` has zero imports from `features/**`
- [ ] `app/**` and `shared/**` direct Firebase/backend reads are reviewed and
  re-homed or explicitly documented as accepted technical exceptions

### Feature Clean Architecture Gates

- [x] Feature domain/application layers are free from Flutter, Firebase, BLoC,
  data, presentation, and technical core imports in the current spot check
- [x] Feature data layers are free from presentation imports in the current spot
  check
- [x] Feature presentation layers are free from direct technical core
  infrastructure imports in the current spot check
- [ ] Architecture boundary enforcement is documented as a repeatable script or
  CI gate, not only manual `rg` checks

### Verification Gates

- [x] `flutter analyze` returns `No issues found!`
- [ ] Final Lane E audit has re-run all gates after the remaining hardening
  lanes complete and has marked the migration complete in the coordination file

## Remaining Work To Reach 100%

1. Remove the remaining `shared/** -> features/**` import.
2. Review direct Firebase/backend calls in `app/**` and `shared/**`, then move
   them behind feature data sources, app-level abstractions, or technical core
   services as appropriate.
3. Add a repeatable architecture boundary verification script or documented
   command block that future chats and CI can run.
4. Re-run final Lane E verification after the cleanup lanes hand off cleanly.
5. Update migration docs and changelogs only after the final gates are green.

## Five Chat Migration Prompts

Use these prompts in separate chats. Each chat must read:

- `AGENTS.md`
- `agent-rules-skills/MASTER_RULES.md`
- `agent-rules-skills/getestimates-master-rules/references/change-log-rules.md`
- `agent-rules-skills/getestimates-master-rules/references/flutter-architecture-rules.md`
- `agent-rules-skills/architecture/ARCHITECTURE.md`
- `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`
- `apps/homeowner-app/docs/architecture/homeowner-clean-architecture-migration-checklist.md`

Each chat must claim its lane in
`apps/homeowner-app/docs/architecture/homeowner-clean-architecture-coordination.md`
before editing and must update the homeowner and repo-wide changelogs before
finishing.

### Prompt 1 - Shared Boundary Cleanup

```md
You are Chat 1 working Lane F - Shared Boundary Cleanup for `apps/homeowner-app`.

Goal:
Make `shared/**` independent from `features/**` according to `ARCHITECTURE.md`.

Scope:
- `apps/homeowner-app/lib/shared/models/home_owner_category_map.dart`
- canonical destination files under `apps/homeowner-app/lib/features/estimates/**`
- consumer imports that currently use the shared category map
- coordination doc and changelogs

Do not edit:
- `apps/homeowner-app/lib/core/**`
- router/startup files
- notification or messaging features
- shared Firebase rules, indexes, storage policy, or backend contracts

Required outcomes:
- remove the import from `shared/models/home_owner_category_map.dart` to `features/estimates/**`
- either move the category map into the owning estimates feature or move the referenced options into a neutral shared value owner
- keep `shared/**` free of all `package:app/features/` imports
- preserve existing estimate category behavior

Success gates:
- `rg -n "package:app/features/" apps/homeowner-app/lib/shared` returns zero
- `flutter analyze` returns `No issues found!`
```

### Prompt 2 - App And Shared Backend Ownership Review

```md
You are Chat 2 working Lane G - App And Shared Backend Ownership Review for `apps/homeowner-app`.

Goal:
Review and clean up direct Firebase/backend reads in `app/**` and `shared/**`
so backend access follows `ARCHITECTURE.md` data-layer ownership.

Scope:
- `apps/homeowner-app/lib/app/notifications/homeowner_notification_navigation.dart`
- `apps/homeowner-app/lib/app/startup/splash_page.dart`
- `apps/homeowner-app/lib/shared/data/inspiration/active_inspiration_firestore_source.dart`
- feature-owned destination data sources/repositories only where needed
- coordination doc and changelogs

Do not edit:
- `apps/homeowner-app/lib/core/**` unless a tiny technical abstraction is required and claimed
- unrelated estimate page UI
- auth UI flow beyond import rewiring
- shared Firebase rules, indexes, storage policy, or backend contracts

Required outcomes:
- move notification estimate lookup behind a feature data/application boundary or an app-level abstraction that does not make route/navigation code own Firestore queries
- review startup FirebaseAuth usage and document whether it is bootstrap-technical or should use an auth/session reader abstraction
- move inspiration Firestore source out of `shared/**` if it is business-owned, or document the accepted technical exception clearly
- keep user-visible behavior stable

Success gates:
- `flutter analyze` returns `No issues found!`
- any remaining Firebase usage in `app/**` or `shared/**` is documented with a clear architecture reason
- no new `core/** -> features/**` or `shared/** -> features/**` dependency is introduced
```

### Prompt 3 - Feature Layer Contract Audit

```md
You are Chat 3 working Lane H - Feature Layer Contract Audit for `apps/homeowner-app`.

Goal:
Audit feature clean-architecture boundaries and fix small violations without broad rewrites.

Scope:
- `apps/homeowner-app/lib/features/**/domain/**`
- `apps/homeowner-app/lib/features/**/application/**`
- `apps/homeowner-app/lib/features/**/data/**`
- `apps/homeowner-app/lib/features/**/presentation/**` import-only fixes where needed
- coordination doc and changelogs

Do not edit:
- router/startup ownership
- shared Firebase rules, indexes, storage policy, or backend contracts
- broad UI rewrites or feature redesigns

Required outcomes:
- domain/application layers remain free of Flutter, Firebase, BLoC, data, presentation, and technical core imports
- data layers do not import presentation
- presentation layers do not call Firebase, Firestore, Storage, SharedPreferences, or technical core data services directly
- any violation that is too large to fix safely is documented as an exact blocker

Success gates:
- run the boundary `rg` commands listed in the checklist doc
- `flutter analyze` returns `No issues found!`
- coordination handoff lists any remaining exact files, or says none
```

### Prompt 4 - Architecture Verification Script

```md
You are Chat 4 working Lane I - Architecture Verification Script for `apps/homeowner-app`.

Goal:
Make the architecture checks repeatable so future chats and CI do not rely on manual memory.

Scope:
- a repo-local script or markdown command block under `apps/homeowner-app/docs/architecture/`
- optional lightweight script under an existing scripts/tools folder if the repo already has one
- migration checklist doc
- coordination doc and changelogs

Do not edit:
- homeowner feature implementation files
- Firebase rules, indexes, storage policy, or backend contracts
- pubspec dependencies unless the repo already has an architecture lint tool configured

Required outcomes:
- document or implement a repeatable command set for:
  - legacy import gates
  - `core/** -> features/**`
  - `shared/** -> features/**`
  - domain/application dependency checks
  - data-to-presentation checks
  - presentation-to-Firebase/core-infrastructure checks
  - `flutter analyze`
- keep the command set Windows/PowerShell friendly
- update the checklist with the verification entry point

Success gates:
- the documented commands run from `E:\Get-Estimates`
- `flutter analyze` returns `No issues found!`
- no implementation files are changed
```

### Prompt 5 - Final Verification And Completion Audit

```md
You are Chat 5 working Lane J - Final Verification And Completion Audit for `apps/homeowner-app`.

Goal:
Only after Chats 1-4 hand off cleanly, verify the homeowner migration is 100% aligned with `ARCHITECTURE.md` and update docs.

Scope:
- coordination doc
- migration checklist doc
- migration plan docs
- changelogs
- final verification commands only

Do not edit:
- app implementation files unless there is a tiny doc-link or import-comment correction
- shared Firebase rules, indexes, storage policy, or backend contracts
- unrelated apps

Required outcomes:
- confirm Chats 1-4 have passed or documented exact blockers
- run all checklist verification commands
- update checklist percentage to 100% only if every gate is green
- update migration docs and coordination handoff with final status
- if any gate fails, keep completion below 100% and document exact blockers

Success gates:
- `rg -n "package:app/(presentation|data|screens|core/auth|core/home_owner)/" apps/homeowner-app/lib apps/homeowner-app/test` returns zero
- `rg -n "package:app/features/" apps/homeowner-app/lib/core` returns zero
- `rg -n "package:app/features/" apps/homeowner-app/lib/shared` returns zero
- all feature boundary `rg` checks in the checklist return zero
- `flutter analyze` returns `No issues found!`
```
