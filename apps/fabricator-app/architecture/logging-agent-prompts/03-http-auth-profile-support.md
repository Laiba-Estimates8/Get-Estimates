# Agent Prompt 03: HTTP Auth Profile Support Logging

You are working in `E:\Get-Estimates` on `apps/fabricator-app`.

## Read First

- `E:\Get-Estimates\AGENTS.md`
- `E:\Get-Estimates\agent-rules-skills\MASTER_RULES.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\change-log-rules.md`
- `E:\Get-Estimates\agent-rules-skills\getestimates-master-rules\references\flutter-architecture-rules.md`
- `E:\Get-Estimates\apps\fabricator-app\architecture\FABRICATOR_LOGGING_CHECKLIST.md`
- `E:\Get-Estimates\apps\fabricator-app\architecture\logging-agent-prompts\DISPATCHER.md`

## Repo / App Path

- Repo root: `E:\Get-Estimates`
- App root: `E:\Get-Estimates\apps\fabricator-app`

## Owned Paths

- `apps/fabricator-app/lib/features/auth/**`
- `apps/fabricator-app/lib/features/profile/**`
- `apps/fabricator-app/lib/features/messaging/**`

## Allowed Shared Files

- `apps/fabricator-app/lib/core/logging/**`
- `apps/fabricator-app/lib/core/services/*.dart`
- `apps/fabricator-app/lib/core/di/modules/*.dart`
- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

## Blocked Paths

- `apps/fabricator-app/lib/features/bid_projects/**`
- `apps/fabricator-app/lib/features/shell/**`

## Goal

Add structured request/response logging for HTTP plus repository-level logging for auth, profile, and support paths.

## Required End State

- instrument HTTP request start, success, and failure where fabricator app uses HTTP clients
- instrument repository-level loads and writes in auth, profile, and messaging/support paths
- log duration, endpoint or document path, route or feature, uid, and trace id
- redact sensitive values including auth headers, OTP values, and phone details where needed
- keep visible user behavior unchanged

## Do Not Do

- do not redesign auth/profile/support UX
- do not expand into bid-project repository internals
- do not replace the existing error monitoring backend flow unless strictly needed for logger reuse

## Required Verification

- `flutter analyze`
- targeted tests if added or updated

## Changelog Requirement

Update:

- `E:\Get-Estimates\changelogs\fabricator\2026-07-08.md`

Update root changelog only if your slice changes shared backend contracts.

## Required Report-Back Format

```md
Slice name:
Owned paths:
Files changed:
HTTP clients or repositories instrumented:
Redaction rules applied:
Structured fields logged:
Verification commands run:
Remaining blockers:
Changelog entry summary:
```
