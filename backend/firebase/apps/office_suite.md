# Office Suite Firebase Migration Rules

## App Role

`apps/office_suite` is the internal operations consumer of the shared Firebase backend, with additional office-specific collections layered into the same project.

## Main Shared Collections Read

- `users`
- `notifications`
- `chat_threads/messages`
- `hr_threads/messages`
- `leads`
- `tasks`
- `reports`
- `tickets`
- `attendance`
- `payroll`
- `salary_logs`
- `finance_transactions`
- `project_receipts`
- `receipt_email_queue`
- `vetting_forms`
- `api_connections`
- `daily_tasks`
- `office_timing`
- `bug_reports`

## Main Shared Collections Write

- office operational collections listed above where rules allow staff role access
- office messaging collections
- attendance and daily-task user-owned records

## Mirror Files

- `apps/office_suite/firestore.rules`
- `apps/office_suite/firestore.indexes.json`

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- `firebase_options.dart`
- Flutter/web platform bootstrap files
- office-specific feature code and local presentation logic

## Files This App Must Never Treat As Local Authority

- app-local mirrored `firestore.rules`
- app-local mirrored `firestore.indexes.json`
- shared Storage policy, even though this app does not currently mirror `storage.rules`

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Update the matching backend docs in `backend/firebase/`.
4. Sync the Office Suite mirror files in the same slice.
5. Update `changelogs/office_suite/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not assume office-only ownership when a collection or role helper is shared across admin/support flows
- do not add office-specific fields to shared identity collections without documenting cross-app impact
- do not remove shared role compatibility logic without checking legacy staff accounts
