# Agent Prompt 02: Startup, Auth, And Notifications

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

- `apps/homeowner-app/lib/main.dart`
- `apps/homeowner-app/lib/app/startup/**`
- `apps/homeowner-app/lib/features/auth/**`
- `apps/homeowner-app/lib/core/services/notification_service.dart`
- `apps/homeowner-app/lib/features/notifications/**`

## Allowed Shared Files

- `apps/homeowner-app/lib/core/logging/**`
- `apps/homeowner-app/lib/core/utils/app_debug_log.dart`
- `apps/homeowner-app/lib/app/router/*.dart`
- `apps/homeowner-app/test/**` only for narrow verification
- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Blocked Paths

- `apps/homeowner-app/lib/features/projects/**`
- `apps/homeowner-app/lib/features/bid_projects/**`
- `apps/homeowner-app/lib/features/messaging/**`
- `apps/homeowner-app/lib/features/estimates/**`
- `apps/homeowner-app/lib/features/profile/**`
- `apps/homeowner-app/lib/features/shell/**`

## Goal

Move the startup, auth, OTP, and notification flows onto `HomeownerLogger` with useful structured logs and trace propagation.

## Required End State

- log startup and bootstrap failures through `HomeownerLogger`
- replace raw or legacy-style auth logging with structured homeowner logger calls where practical
- log OTP send, restore, verify, and failure paths consistently
- log homeowner auth gate prompt, auth-required resume, and dismissed or granted outcomes
- log notification setup, token persistence, payload routing, and foreground or background failures through the shared logger
- keep existing homeowner startup, auth, and notification behavior unchanged

## Do Not Do

- do not refactor homeowner auth product logic
- do not change notification routing behavior except where needed for logger context
- do not widen into projects, estimates, or messaging-center internals

## Required Verification

- `flutter analyze`
- targeted tests if added or updated

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\homeowner\2026-07-08.md`

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
Startup logging changes:
Auth and OTP logging changes:
Notification logging changes:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
