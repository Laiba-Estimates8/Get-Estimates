# Homeowner Clean Architecture Migration Checklist

Last updated: 2026-07-07

This checklist tracks `apps/homeowner-app` against
`agent-rules-skills/architecture/ARCHITECTURE.md`.

## Current Completion

Overall migration-gate completion: **100%**

Score basis: **21 of 21 verification gates are green in the same worktree.**

Legacy deletion completion: **100%**

Strict architecture verification completion: **100%**

Post-migration hardening completion: **not scored here**. The migration gates
are complete, but deeper quality work such as dependency injection cleanup,
presentation-to-data construction reduction, offline-first depth, and test
coverage should continue as follow-up hardening.

## Current Verification Snapshot

Last full app analysis refresh: 2026-07-07.

Current result:

- `flutter analyze` in `apps/homeowner-app`: `No issues found!`
- `verify-homeowner-architecture.ps1 -Strict -SkipAnalyze`: passed
- legacy import gates: passed
- router legacy import gate: passed
- `core/** -> features/**` gate: passed
- `shared/** -> features/**` gate: passed
- feature domain/application boundary gate: passed
- feature data-to-presentation boundary gate: passed
- feature presentation-to-Firebase/core-infrastructure gate: passed

Run the final verifier from the repo root:

```powershell
powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict
```

Run fast boundary-only verification when analyzer is being run separately:

```powershell
powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict -SkipAnalyze
```

The script encodes these checks:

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
  re-homed or accepted as app/bootstrap ownership where appropriate

### Feature Clean Architecture Gates

- [x] Feature domain/application layers are free from Flutter, Firebase, BLoC,
  data, presentation, and technical core imports under the verifier rules
- [x] Feature data layers are free from presentation imports
- [x] Feature presentation layers are free from direct Firebase and strict
  technical core infrastructure imports
- [x] Architecture boundary enforcement is documented as a repeatable script

### Verification Gates

- [x] `flutter analyze` returns `No issues found!`
- [x] `verify-homeowner-architecture.ps1 -Strict -SkipAnalyze` passes
- [x] Final Lane J audit has re-run the gates and recorded the current status

## New Plan: Post-Migration Hardening

The verified migration is complete. The next work should improve architecture
depth without reopening legacy folders or weakening the strict gates.

### Phase 1 - Composition And Dependency Injection Hardening

- Replace presentation-owned concrete repository/data construction with
  feature accessors, Cubit factories, or app-level composition where practical.
- Keep presentation dependent on Cubits/use cases first, not data services.
- Success gate: strict verifier and `flutter analyze` stay green.

### Phase 2 - Presentation-To-Data Dependency Reduction

- Audit imports from `features/**/presentation/**` to `features/**/data/**`.
- Move direct data-support calls behind Cubits, use cases, or presentation-safe
  feature facades where the change is low risk.
- Document any temporary compatibility facade that remains.

### Phase 3 - Offline-First And Recovery Depth

- Review auth, estimates, projects, messaging, and notifications for cached
  read, pending state, retry, and recovery behavior.
- Prioritize journeys that users notice on weak networks: OTP resume, saved
  estimates, project bids, chat, and notification deep links.

### Phase 4 - Test Coverage For Migrated Boundaries

- Add focused tests for repository contracts, Cubits, and high-risk mappers.
- Start with bid project flows, saved estimates, auth OTP resume, notification
  navigation, and inspiration gallery support.

### Phase 5 - Final Release Readiness Audit

- Re-run strict verifier and full analyzer.
- Smoke-test the homeowner journeys manually or with integration tests.
- Keep this checklist at 100% only while all migration gates remain green.

## Next Five Chat Prompts

Use these prompts only for post-migration hardening. They are not required to
complete the migration gates.

### Prompt 1 - Composition Hardening

```md
You are Chat 1 working Homeowner Post-Migration Hardening - Composition.

Goal:
Reduce presentation-owned concrete repository/data construction without changing behavior.

Scope:
- auth, notifications, checkout, estimates, projects, messaging, inspiration, and shell feature access/factory wiring
- docs and changelogs

Do not edit:
- Firebase rules, indexes, storage policy, or backend contracts
- legacy folder structure

Success gates:
- `verify-homeowner-architecture.ps1 -Strict -SkipAnalyze` passes
- `flutter analyze` returns `No issues found!`
```

### Prompt 2 - Presentation-To-Data Import Audit

```md
You are Chat 2 working Homeowner Post-Migration Hardening - Presentation/Data Imports.

Goal:
Audit `features/**/presentation/**` imports of `features/**/data/**` and move low-risk cases behind Cubits, use cases, or feature facades.

Success gates:
- strict verifier stays green
- analyzer stays green
- exact remaining temporary presentation-to-data imports are documented
```

### Prompt 3 - Offline-First Recovery Review

```md
You are Chat 3 working Homeowner Post-Migration Hardening - Offline Recovery.

Goal:
Review weak-network and resume behavior for OTP, saved estimates, projects, bids, chat, and notifications.

Success gates:
- no Firebase/backend contract changes unless explicitly documented and approved
- strict verifier and analyzer stay green
- gaps are documented with small implementation fixes where safe
```

### Prompt 4 - Boundary Test Coverage

```md
You are Chat 4 working Homeowner Post-Migration Hardening - Tests.

Goal:
Add focused tests for the migrated clean-architecture boundaries.

Start with:
- auth OTP resume/use cases
- bid project Cubit/repository contracts
- saved estimate data services
- notification navigation payload handling

Success gates:
- added tests pass
- strict verifier and analyzer stay green
```

### Prompt 5 - Release Readiness Audit

```md
You are Chat 5 working Homeowner Post-Migration Hardening - Release Audit.

Goal:
Re-run final architecture, analyzer, and high-value smoke checks after hardening.

Required commands:
- `powershell -ExecutionPolicy Bypass -File apps/homeowner-app/docs/architecture/verify-homeowner-architecture.ps1 -Strict`
- `flutter analyze`

Required outcome:
- update checklist/changelogs with final hardening status
- do not reduce migration completion unless a gate regresses
```
