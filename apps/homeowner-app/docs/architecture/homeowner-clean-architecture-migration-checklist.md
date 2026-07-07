# Homeowner Clean Architecture Migration Checklist

Last updated: 2026-07-07

This checklist tracks the homeowner app migration against
`agent-rules-skills/architecture/ARCHITECTURE.md`.

## Current Completion

Overall architecture completion: **90%**

Score basis: 19 of 21 migration gates are currently green.

Legacy deletion completion: **100%**

Strict architecture completion: **90%**

The major legacy migration is complete. The repeatable architecture checks now
run from the repo root, app/shared/core import gates are green, and
`flutter analyze` is green. The migration is not yet 100% because strict
presentation-boundary warnings still remain, and the scoped cleanup lanes for
those warnings have not yet handed off cleanly.

## Current Verification Snapshot

Last full app analysis refresh: 2026-07-07.

Current result: `flutter analyze` is green, strict architecture verification is
still red only because feature presentation files import Firebase packages or
technical `core/**` helpers directly.

Latest Lane J re-run on `2026-07-07`: legacy import gates, `core/** ->
features/**`, `shared/** -> features/**`, and the default verification script
all stayed green; only strict presentation-boundary verification remained red.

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
- Direct Firebase/backend reads in `app/**` and `shared/**`: passed
- Domain/application dependency search: passed
- Data-to-presentation dependency search: passed
- `flutter analyze`: passed with `No issues found!`
- Presentation-to-Firebase/core-infrastructure check: warning in default mode,
  failure in `-Strict` mode because current presentation files still import
  Firebase and core infrastructure directly
- Repeatable verification script: runs successfully from the repo root and
  reports the current strict-boundary warning set

Additional architecture review notes:

- The current strict architecture blockers surfaced by the script are
  presentation-layer imports of Firebase packages and technical core
  infrastructure.
- The latest `verify-homeowner-architecture.ps1 -Strict -SkipAnalyze` run on
  2026-07-07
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
  ownership gate remains green and the strict presentation-boundary warnings
  are cleared or explicitly accepted in the docs.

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
- [x] `app/**` and `shared/**` direct Firebase/backend reads are reviewed and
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

1. Complete Lanes K-N so the strict script stops reporting feature
   presentation-layer Firebase and technical core infrastructure imports.
2. Re-run final Lane J verification after those lanes hand off cleanly and
   `verify-homeowner-architecture.ps1 -Strict` stops reporting the current
   presentation-boundary file list.
3. Update the checklist percentage to 100% only when `verify-homeowner-architecture.ps1 -Strict`
   and `flutter analyze` are both green in the same worktree.

## Next Five Chat Migration Prompts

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

### Prompt 1 - Auth And Onboarding Presentation Boundary

```md
You are Chat 1 working Lane K - Auth And Onboarding Presentation Boundary for `apps/homeowner-app`.

Goal:
Remove direct Firebase and technical core imports from auth/onboarding presentation files according to `ARCHITECTURE.md`.

Scope:
- `apps/homeowner-app/lib/features/auth/presentation/**`
- `apps/homeowner-app/lib/features/onboarding/presentation/**`
- auth feature application/data/domain destinations needed for presentation cutover
- coordination doc and changelogs

Do not edit:
- estimate, bid project, messaging, shell, inspiration, or space designer features
- `apps/homeowner-app/lib/core/**` except deleting an import from presentation consumers
- router/startup files
- shared Firebase rules, indexes, storage policy, or backend contracts

Required outcomes:
- move FirebaseAuth, Cloud Functions, Firebase Core, notification-service, and local-storage presentation usage behind auth/onboarding Cubits, use cases, data sources, repositories, or startup/session abstractions
- keep auth/onboarding UI behavior stable
- do not reintroduce `core/** -> features/**` or `shared/** -> features/**`

Success gates:
- `powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict -SkipAnalyze` no longer reports auth/onboarding presentation files
- `flutter analyze` returns `No issues found!`
```

### Prompt 2 - Bid Projects, Projects, Messaging, Profile Presentation Boundary

```md
You are Chat 2 working Lane L - Bid Projects, Projects, Messaging, Profile Presentation Boundary for `apps/homeowner-app`.

Goal:
Remove direct Firebase and technical core imports from bid project, project, messaging, and profile presentation files.

Scope:
- `apps/homeowner-app/lib/features/bid_projects/presentation/**`
- `apps/homeowner-app/lib/features/projects/presentation/**`
- `apps/homeowner-app/lib/features/messaging/presentation/**`
- `apps/homeowner-app/lib/features/profile/presentation/**`
- matching feature application/data/domain files needed to preserve behavior
- coordination doc and changelogs

Do not edit:
- auth/onboarding, estimates, shell, inspiration, or space designer presentation files
- router/startup files
- `apps/homeowner-app/lib/core/**` except removing presentation imports
- shared Firebase rules, indexes, storage policy, or backend contracts

Required outcomes:
- move Cloud Firestore, FirebaseAuth, and app-error-monitoring usage behind feature repositories/use cases/Cubits or safe presentation-facing abstractions
- keep vendor chat, project bids, project cards, live chat, and fabricator profile behavior stable
- document any intentionally accepted presentation exception instead of hiding it

Success gates:
- strict script no longer reports the scoped presentation files
- `flutter analyze` returns `No issues found!`
- no new `core/** -> features/**` or `shared/** -> features/**` dependency is introduced
```

### Prompt 3 - Estimates And Checkout Presentation Boundary

```md
You are Chat 3 working Lane M - Estimates And Checkout Presentation Boundary for `apps/homeowner-app`.

Goal:
Remove direct Firebase and technical core imports from estimate and checkout presentation files.

Scope:
- `apps/homeowner-app/lib/features/estimates/**/presentation/**`
- `apps/homeowner-app/lib/features/checkout/presentation/**`
- matching estimates/checkout application/data/domain files needed to preserve behavior
- coordination doc and changelogs

Do not edit:
- auth/onboarding, bid projects, projects, messaging, profile, shell, inspiration, or space designer presentation files
- router/startup files
- shared Firebase rules, indexes, storage policy, or backend contracts

Required outcomes:
- move Firestore, FirebaseAuth, PDF/image core cache helpers, and app-error-monitoring usage behind estimate/checkout data/application boundaries or safe presentation-facing abstractions
- keep saved estimates, estimate summaries, payment proof, and PDF behavior stable
- split work incrementally and document any file too large to safely finish

Success gates:
- strict script no longer reports scoped estimates/checkout presentation files
- `flutter analyze` returns `No issues found!`
- no new `core/** -> features/**` or `shared/** -> features/**` dependency is introduced
```

### Prompt 4 - Inspiration, Shell, And Space Designer Presentation Boundary

```md
You are Chat 4 working Lane N - Inspiration, Shell, And Space Designer Presentation Boundary for `apps/homeowner-app`.

Goal:
Remove direct Firebase and technical core imports from inspiration, shell, and space designer presentation files.

Scope:
- `apps/homeowner-app/lib/features/inspiration_gallery/presentation/**`
- `apps/homeowner-app/lib/features/shell/presentation/**`
- `apps/homeowner-app/lib/features/space_designer/presentation/**`
- matching feature application/data/domain files needed to preserve behavior
- coordination doc and changelogs

Do not edit:
- auth/onboarding, bid projects, projects, messaging, profile, estimates, or checkout presentation files
- router/startup files
- Firebase rules, indexes, storage policy, or backend contracts

Required outcomes:
- move Firestore and core image/cache/monitoring helper imports behind feature data/application boundaries or safe presentation-facing abstractions
- keep inspiration gallery, product details, shell/home, ceilings browse, and space designer behavior stable
- document exact blockers if any large UI/data coupling cannot be safely resolved

Success gates:
- strict script no longer reports scoped inspiration/shell/space-designer presentation files
- `flutter analyze` returns `No issues found!`
- no new `core/** -> features/**` or `shared/** -> features/**` dependency is introduced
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
