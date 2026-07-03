# Agent Prompt 01: Auth Completion

You are working in `E:\Get-Estimates` on `apps/fabricator-app`.

## Read First

- `E:\Get-Estimates\AGENTS.md`
- `E:\Get-Estimates\agent-rules-skills\MASTER_RULES.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\change-log-rules.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`
- `E:\Get-Estimates\apps\fabricator-app\architecture\FABRICATOR_MIGRATION_CHECKLIST.md`

## Repo / App Path

- Repo root: `E:\Get-Estimates`
- App root: `E:\Get-Estimates\apps\fabricator-app`

## Owned Paths

- `apps/fabricator-app/lib/features/auth/**`

## Blocked Paths

- `apps/fabricator-app/lib/features/shell/**`
- `apps/fabricator-app/lib/features/notifications/**`
- `apps/fabricator-app/lib/features/inspiration_gallery/**`
- `apps/fabricator-app/lib/features/estimates/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`
- `apps/fabricator-app/lib/features/bid_projects/**`

## Goal

Finish the auth feature migration so the remaining sign-in, OTP, phone verification, and verification-submission pages follow the approved GetEstimates clean architecture pattern.

Keep all current routes, route payload meaning, and visible UI behavior stable.

## Current Legacy Hotspots

- `apps/fabricator-app/lib/features/auth/presentation/pages/login_signup_page_four_phone_number.dart`
- `apps/fabricator-app/lib/features/auth/presentation/pages/login_signup_page_five_otp_verification.dart`
- `apps/fabricator-app/lib/features/auth/presentation/pages/login_signup_page_six_sign_in.dart`
- `apps/fabricator-app/lib/features/auth/presentation/pages/fabricator_verification_page.dart`
- `apps/fabricator-app/lib/features/auth/presentation/pages/splash_page.dart`

Current debt in owned paths:

- page-owned OTP and sign-in orchestration still remains in the flow pages
- `RouteArgs` parsing and restore logic still runs in presentation
- verification dialog restore/visibility behavior is still heavily page-owned
- startup and post-auth navigation cleanup is not fully finished

## Required End State

- add or finish auth Cubits/Blocs for phone entry, OTP verification, sign-in, and verification submission
- move remaining page-owned OTP/sign-in flow behavior behind feature state + use cases
- reduce direct auth exception handling in pages
- reduce `RouteArgs`, raw route-map, and widget lifecycle ownership where practical
- keep Firebase/Auth access out of touched presentation code
- keep auth work inside `lib/features/auth/`

## Allowed Shared Files

- `apps/fabricator-app/lib/core/di/modules/auth_dependencies.dart`
- `apps/fabricator-app/lib/core/router/*.dart`
- `apps/fabricator-app/test/app/di/injection_test.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-03.md`

## Do Not Do

- do not touch other feature folders
- do not refactor router/DI files beyond what auth strictly needs
- do not migrate adjacent shell/profile/messaging flows
- do not edit root Firebase files unless your slice changes actual config/rules/indexes
- if a dependency is owned by another lane, stop and report the blocker

## Required Tests

- auth Cubit/Bloc tests for any new presentation state owner
- auth use-case tests for any new flow orchestration
- update existing auth tests if behavior moved but stayed functionally the same

## Required Verification Commands

- `flutter analyze`
- `flutter test`

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-03.md`

Update root changelog only if your auth slice becomes shared or rules-related.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Legacy imports removed:
Direct Firebase/local-storage calls removed from presentation:
New repositories/use cases/Cubits added:
Tests added or updated:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
