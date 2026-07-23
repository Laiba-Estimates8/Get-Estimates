# Office Suite Firebase Migration Rules

## App Role

`apps/office_suite` is the internal operations consumer of the shared Firebase backend, with additional office-specific collections layered into the same project.

## Root-Only Firebase Authority

This app must never recreate or treat any app-local Firebase CLI config as shared backend authority.

Shared Firebase deployment authority is only:

- root `firebase.json`
- root `.firebaserc`
- root `firestore.rules`
- root `firestore.indexes.json`
- root `storage.rules`
- root `storage.cors.json`
- shared Functions package at `backend/firebase/functions`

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
- `monthly_employee_report_deliveries` (HR/elevated read-only delivery audit)
- `vetting_forms`
- `api_connections`
- `daily_tasks`
- `office_timing`
- `bug_reports`

## Main Shared Collections Write

- office operational collections listed above where rules allow staff role access
- office messaging collections
- attendance and daily-task user-owned records

Attendance records written by browser extension version `2.0.35` or later may include `lateArrivalMinutes`, `lateArrivalFineAmount`, `lateArrivalFineReason`, and typed `fineHistory` entries. Consumers must keep late-arrival fines separate from break fines and add them only when presenting a total.

## Mirror Files

- none currently

## App-Local Files Allowed To Change Without Root Backend Contract Changes

- `firebase_options.dart`
- Flutter/web platform bootstrap files
- office-specific feature code and local presentation logic

## Files This App Must Never Treat As Local Authority

- root `firebase.json`
- root `.firebaserc`
- root `firestore.rules`
- root `firestore.indexes.json`
- root `storage.rules`
- root `storage.cors.json`
- `backend/firebase/functions`
- shared collection semantics

## Required Workflow For Shared Backend Changes

1. Read `backend/firebase/README.md` and the relevant contract docs.
2. Update the root deploy file first if the backend contract changes.
3. Update the matching backend docs in `backend/firebase/`.
4. Update `changelogs/office_suite/YYYY-MM-DD.md` and `changelogs/YYYY-MM-DD.md` when shared governance changed.

## Cautions

- do not assume office-only ownership when a collection or role helper is shared across admin/support flows
- do not add office-specific fields to shared identity collections without documenting cross-app impact
- do not remove shared role compatibility logic without checking legacy staff accounts
- do not recreate app-level `firebase.json`, `.firebaserc`, shared rules, shared indexes, shared storage policy, or app-local `functions/` folders
- do not create a new Firebase deploy entry point under `apps/office_suite`
