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

Refine the already-landed homeowner logger foundation and route logging so the shared logger surface is cleaner, route events stay consistent, and remaining lanes can reuse the infrastructure safely.

## Required End State

- treat the homeowner logger foundation and named-route logging as already present
- reduce avoidable duplication in homeowner logger helpers or metadata shaping if any remains
- validate homeowner route logs for:
  - navigation start
  - navigation complete
  - route pop
  - blocked protected-route attempts
- ensure route logs keep path, route name, feature, and `traceId` aligned
- tighten redaction behavior only where real gaps remain
- preserve current zero-duration route transitions and route destinations
- add or update logging tests only if the refinements change logger behavior

## Do Not Do

- do not rebuild the homeowner logger foundation from scratch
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
Logger primitives refined:
Route logging fixes made:
Redaction fixes made:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
