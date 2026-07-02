---
name: getestimates-master-rules
description: Apply GetEstimates repository delivery standards, mandatory app-specific and repo-wide changelog workflow, and Flutter migration rules. Use when working anywhere in the Get-Estimates repo, especially before editing Flutter apps, Firebase flows, architecture, or any end-user feature that must be documented in `changelogs/`.
---

# GetEstimates Master Rules

## Quick Start

1. Read `../MASTER_RULES.md`.
2. Read `references/change-log-rules.md` before any file, config, or content change.
3. Read `references/flutter-architecture-rules.md` before changing Flutter code in `apps/`.
4. If the task touches Firebase, Firestore, Storage, or app Firebase config, read `references/firebase-shared-rules-workflow.md` and review the root shared Firebase files.
5. Identify every affected app changelog folder from the changelog rules mapping.
6. Create or update each affected app daily file before closing the task.
7. Update the repo-wide `changelogs/YYYY-MM-DD.md` file when the change is shared or rules-related.
8. Write the final user summary in end-user language first, then add technical notes only when helpful.

## Workflow

- Treat `AGENTS.md` as the repo discovery file and `../MASTER_RULES.md` as the operational source of truth.
- Use the changelog rules for every repo change, including internal work. If there is no visible UI change, say that clearly and explain the reliability or maintainability benefit.
- Use the Flutter architecture rules for all new work and for any touched legacy code that can be migrated safely without a rewrite.
- Treat the root Firebase files as the shared-project source of truth; app-local Firebase files must be reconciled back to the repo root in the same task.
- Keep migration incremental: move business logic out of screens first, then into use cases and repositories, then split data sources and caching as needed.
- Default to Flutter BLoC or Cubit as the ViewModel layer for new or migrated presentation logic.
- If the user gives a specific changelog date, use that exact date. Otherwise use the current local date in `YYYY-MM-DD` format.
- If a rule cannot be followed because of a hard repo constraint, document the exception in the changelog and mention it in the final response.

## Rule Files

- Master workflow: `../MASTER_RULES.md`
- Changelog standard: `references/change-log-rules.md`
- Flutter migration standard: `references/flutter-architecture-rules.md`
- Firebase shared rules workflow: `references/firebase-shared-rules-workflow.md`

## Deliverables

- Leave the repo with updated app-specific changelog entries and a repo-wide changelog entry when applicable.
- Keep any new Flutter work aligned to feature-based clean architecture, MVVM with Flutter BLoC, use cases, repository contracts and implementations, and offline-first rules.
- Make exceptions explicit instead of silently bypassing the standards.
