# Agent Prompt 01: Homeowner Logger Foundation And Routing

You are working in `E:\Get-Estimates` on `apps/homeowner-app`.

## Read First

- `E:\Get-Estimates\AGENTS.md`
- `E:\Get-Estimates\agent-rules-skills\MASTER_RULES.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\change-log-rules.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`
- `E:\Get-Estimates\apps\homeowner-app\architecture\HOMEOWNER_LOGGING_CHECKLIST.md`
- `E:\Get-Estimates\apps\homeowner-app\architecture\logging-agent-prompts\DISPATCHER.md`

## Repo / App Path

- Repo root: `E:\Get-Estimates`
- App root: `E:\Get-Estimates\apps\homeowner-app`

## Owned Paths

- `apps/homeowner-app/lib/core/logging/**`
- `apps/homeowner-app/lib/core/navigation/**`

## Allowed Shared Files

- `apps/homeowner-app/lib/app/router/*.dart`
- `apps/homeowner-app/lib/app/app.dart`
- `apps/homeowner-app/lib/core/utils/app_debug_log.dart`
- `apps/homeowner-app/pubspec.yaml`
- `apps/homeowner-app/pubspec.lock`
- `apps/homeowner-app/test/**` only for owned logging verification
- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Blocked Paths

- `apps/homeowner-app/lib/features/auth/**`
- `apps/homeowner-app/lib/features/projects/**`
- `apps/homeowner-app/lib/features/bid_projects/**`
- `apps/homeowner-app/lib/features/messaging/**`
- `apps/homeowner-app/lib/features/estimates/**`
- `apps/homeowner-app/lib/features/notifications/**`
- `apps/homeowner-app/lib/features/profile/**`
- `apps/homeowner-app/lib/features/shell/**`

## Goal

Introduce the homeowner logger foundation and route logging so the rest of the homeowner app can move onto one shared logger without changing visible route behavior.

## Required End State

- add the `logger` package to homeowner app if missing
- create homeowner logging primitives under `lib/core/logging/`
- make `HomeownerLogger` the one public homeowner logging entry point
- redirect `appDebugLog` and `appDebugStack` into `HomeownerLogger`
- add named-route logging around `AppRouter.onGenerateRoute`
- ensure route logs include:
  - navigation start
  - navigation complete
  - route pop
  - blocked protected-route attempts
- preserve current zero-duration route transitions and route destinations
- add or update logging tests for redaction and route behavior as needed

## Do Not Do

- do not instrument homeowner feature repositories directly
- do not change homeowner business behavior
- do not migrate homeowner router away from named routes

## Required Verification

- `flutter analyze`
- targeted logging tests if added or updated

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Logger primitives added:
Route logging changes:
Redaction coverage changes:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
