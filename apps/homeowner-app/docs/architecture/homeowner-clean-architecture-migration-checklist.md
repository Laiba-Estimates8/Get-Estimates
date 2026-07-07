# Homeowner Clean Architecture Migration Checklist

Last updated: 2026-07-07

This checklist tracks the homeowner app migration against
`agent-rules-skills/architecture/ARCHITECTURE.md`.

## Current Completion

Overall architecture completion: **86%**

Score basis: 18 of 21 migration gates are currently green.

Legacy deletion completion: **100%**

Strict architecture completion: **86%**

The major legacy migration is complete. The repeatable architecture checks now
run from the repo root, every checklist `rg` command is green, and
`flutter analyze` is green, but the worktree is not yet final-audit clean
because strict boundary warnings still remain.

## Current Verification Snapshot

Architecture verification entry point from the repo root:

```powershell
powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1
```

Strict CI/final-gate mode from the repo root:

```powershell
powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict
```

Fast boundary-only mode when `flutter analyze` is being run separately:

```powershell
powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -SkipAnalyze
```

Commands encoded by the script on 2026-07-07:

```powershell
rg -n 'package:app/(presentation|data|screens|core/auth|core/home_owner)/' apps/homeowner-app/lib apps/homeowner-app/test
rg -n 'package:app/(data|presentation|screens)/' apps/homeowner-app/lib/app/router/app_router.dart
rg -n 'package:app/features/' apps/homeowner-app/lib/core
rg -n 'package:app/features/' apps/homeowner-app/lib/shared
rg -n '(package:app/features/[^''";]+/(data|presentation)/|package:app/core/|package:(flutter|flutter_bloc|bloc|dio|http)/|cloud_firestore|cloud_functions|firebase_|firebase_auth|firebase_storage|shared_preferences|sqflite)' apps/homeowner-app/lib/features -g '**/domain/**/*.dart' -g '**/application/**/*.dart'
rg -n 'package:app/(features/[^''";]+/presentation|shared/(widgets|presentation))/' apps/homeowner-app/lib/features -g '**/data/**/*.dart'
rg -n '(package:app/core/(database|images|network|persistence|services|storage|sync)/|package:(cloud_firestore|cloud_functions|firebase_auth|firebase_storage|shared_preferences)/|firebase_)' apps/homeowner-app/lib/features -g '**/presentation/**/*.dart'
flutter analyze
```

Results:

- Legacy folder import search: passed
- Router legacy import search: passed
- `core/** -> features/**` search: passed
- `shared/** -> features/**` search: passed
- Domain/application dependency search: passed
- Data-to-presentation dependency search: passed
- `flutter analyze`: passed with `No issues found!`
- Presentation-to-Firebase/core-infrastructure check: warning in default mode,
  failure in `-Strict` mode because current presentation files still import
  Firebase and core infrastructure directly
- Repeatable verification script: runs successfully from the repo root and
  reports the current strict-boundary warning set

Additional architecture review notes:

- `apps/homeowner-app/lib/app/notifications/homeowner_notification_navigation.dart`
  still performs Firebase reads from `app/**` despite the earlier Lane G
  handoff claiming this had been cut over
- `apps/homeowner-app/lib/app/startup/splash_page.dart` still reads FirebaseAuth
  during startup despite the earlier Lane G handoff claiming startup now flowed
  fully through the auth session boundary
- `apps/homeowner-app/lib/shared/data/inspiration/active_inspiration_firestore_source.dart`
  still exists and performs Firestore reads from `shared/**` despite the
  earlier Lane G handoff claiming this file had been deleted
- The current strict architecture blockers surfaced by the script are
  presentation-layer imports of Firebase packages and technical core
  infrastructure.
- The latest `verify-homeowner-architecture.ps1 -Strict -SkipAnalyze` run
  failed on these exact presentation files:
  `apps/homeowner-app/lib/features/auth/presentation/navigation/homeowner_auth_gate.dart`,
  `apps/homeowner-app/lib/features/auth/presentation/pages/login_signup_page_one.dart`,
  `apps/homeowner-app/lib/features/auth/presentation/pages/login_signup_page_four_phone_number.dart`,
  `apps/homeowner-app/lib/features/auth/presentation/pages/login_signup_page_five_otp_verification.dart`,
  `apps/homeowner-app/lib/features/auth/presentation/pages/login_signup_page_six_sign_in.dart`,
  `apps/homeowner-app/lib/features/auth/presentation/support/phone_auth_error_messages.dart`,
  `apps/homeowner-app/lib/features/auth/presentation/widgets/homeowner_guest_phone_auth_sheet.dart`,
  `apps/homeowner-app/lib/features/bid_projects/presentation/pages/homeowner_bid_vendor_chat_page.dart`,
  `apps/homeowner-app/lib/features/bid_projects/presentation/pages/homeowner_project_bids_page.dart`,
  `apps/homeowner-app/lib/features/bid_projects/presentation/widgets/home_owner_marketplace_estimate_price_card.dart`,
  `apps/homeowner-app/lib/features/checkout/presentation/pages/homeowner_checkout_payment_proof_page.dart`,
  `apps/homeowner-app/lib/features/estimates/aluminum_panels/presentation/pages/homeowner_aluminum_panels_summary_page.dart`,
  `apps/homeowner-app/lib/features/estimates/ceilings/presentation/pages/homeowner_ceilings_page.dart`,
  `apps/homeowner-app/lib/features/estimates/ceilings/presentation/pages/homeowner_ceilings_estimate_page.dart`,
  `apps/homeowner-app/lib/features/estimates/main_gate/presentation/pages/homeowner_main_gate_estimate_page.dart`,
  `apps/homeowner-app/lib/features/estimates/safety_grills/presentation/pages/homeowner_safety_grills_estimate_page.dart`,
  `apps/homeowner-app/lib/features/estimates/saved_estimates/presentation/pages/homeowner_estimates_page.dart`,
  `apps/homeowner-app/lib/features/estimates/shared/presentation/support/homeowner_estimate_pdf_builder.dart`,
  `apps/homeowner-app/lib/features/estimates/shared/presentation/support/saved_estimate_navigation.dart`,
  `apps/homeowner-app/lib/features/estimates/windows/presentation/pages/homeowner_window_estimate_summary_page.dart`,
  `apps/homeowner-app/lib/features/inspiration_gallery/presentation/pages/home_owner_inspiration_gallery_page.dart`,
  `apps/homeowner-app/lib/features/inspiration_gallery/presentation/pages/home_owner_inspiration_product_details_page.dart`,
  `apps/homeowner-app/lib/features/messaging/presentation/pages/homeowner_live_chat_page.dart`,
  `apps/homeowner-app/lib/features/onboarding/presentation/pages/onboarding_page_two.dart`,
  `apps/homeowner-app/lib/features/onboarding/presentation/pages/onboarding_page_three.dart`,
  `apps/homeowner-app/lib/features/profile/presentation/pages/homeowner_fabricator_profile_page.dart`,
  `apps/homeowner-app/lib/features/projects/presentation/pages/homeowner_projects_page.dart`,
  `apps/homeowner-app/lib/features/projects/presentation/widgets/home_owner_bid_project_summary_card.dart`,
  `apps/homeowner-app/lib/features/shell/presentation/pages/home_owner_home_page.dart`,
  `apps/homeowner-app/lib/features/space_designer/presentation/pages/home_owner_space_designer_page.dart`
- Final completion should stay below 100% until the app/shared backend
  ownership exceptions and strict presentation-boundary warnings are resolved
  or explicitly accepted in the docs.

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
- [x] `shared/**` has zero imports from `features/**`
- [ ] `app/**` and `shared/**` direct Firebase/backend reads are reviewed and
  re-homed or explicitly documented as accepted technical exceptions

### Feature Clean Architecture Gates

- [x] Feature domain/application layers are free from Flutter, Firebase, BLoC,
  data, presentation, and technical core imports in the current spot check
- [x] Feature data layers are free from presentation imports in the current spot
  check
- [ ] Feature presentation layers are free from direct Firebase and technical
  core infrastructure imports
- [x] Architecture boundary enforcement is documented as a repeatable script or
  CI gate, not only manual `rg` checks

### Verification Gates

- [x] `flutter analyze` returns `No issues found!`
- [ ] Final Lane J audit has re-run all gates after the remaining hardening
  lanes complete and has marked the migration complete in the coordination file

## Remaining Work To Reach 100%

1. Review direct Firebase/backend calls in `app/**` and `shared/**`, then move
   them behind feature data sources, app-level abstractions, or technical core
   services as appropriate, or explicitly document them as accepted technical
   exceptions.
2. Move presentation-layer Firebase and technical core infrastructure imports
   behind feature data/application boundaries.
3. Re-run final Lane J verification after the cleanup lanes hand off cleanly.
4. Update migration docs and changelogs only after the final strict gates are
   green.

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
