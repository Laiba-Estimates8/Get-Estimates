# Office Suite site visits and Google Sheets

## Current delivery status

Prepared locally on 2026-10-12. Not deployed or enabled. Firebase reauthentication
restored read access; the backend contains 30 SiteVisit tasks, 11 marked for another
visit. One has no follow-up date and one has no site address. All are preserved.
All 30 are assigned to the MAG department; Employee Name comes from the task's
assignedToName, not a guessed users/MAG profile. Browser inspection found five
existing Lead Master entries. The user chose historical fill only and declined
the persistent Editor grant, so continuous sync remains inactive.

## Contract

- Target spreadsheet: `1bOGI80BQgUXDRJ8GsTfZMKuBoweFZHqzsGx2fa41Y7Q`.
- Dedicated `Office Visits` tab, leaving Lead Master, Assignment Log, Status
  History and Instructions untouched. Existing Lead Master rows are not imported
  automatically because their assignment names and statuses have different semantics.
- `tasks` remains the authoritative app collection. Export `SiteVisit`, legacy
  tasks without taskType (the app defaults them to SiteVisit), and `FollowUp`.
  Include every visit's needsAnotherVisit and nextVisitDate fields; these drive
  the Office Suite Follow Up tab.
- Existing Save behavior persists to Firestore. The enabled reconciler runs every
  minute and exports saved records. This is eventual sync, not an atomic dual save.
- New spreadsheet rows require Task Type, a real employee UID in Assigned To, and Site Address.
  Use ISO date text (YYYY-MM-DD or an ISO timestamp), and Yes/No for flags.
  Leave Task ID empty for a new row; the sync assigns a durable ID before creating
  its Pending task. Existing assignments may contain the department MAG; new rows
  need an active Office employee UID. The employee must be active Office staff. Assigning a record
  to someone else's UID makes it visible in that employee's Office workspace.
- Existing rows allow visit-detail edits. Assignment, task type, approval status,
  review history, geo verification, and creator fields cannot be changed via Sheet.
- Sheet editors are trusted visit-data operators. Limit editor sharing accordingly;
  the server performs allowlisted writes rather than using Firestore client rules.
- Stable IDs, a Firestore lease, baseline comparison and update-time preconditions
  avoid duplicate imports and lost concurrent Office edits. Overlapping edits stop
  that record. Deleting rows or tasks does not delete the other copy.
- `office_sheet_sync` contains server-only leases, per-task baselines and errors.
  Root Firestore rules' default deny protects it; no client grant or new index is
  required. No Storage policy, app bootstrap, or Firebase deployment shape changes.

## Activation and verification

1. Restore Firebase login and run the read-only backend audit before any backfill.
   Reconcile tasks by taskType, needsAnotherVisit, and nextVisitDate; do not infer
   backend counts from the five existing spreadsheet examples.
2. Verify the function runtime service account and Sheets API availability. Share
   only this spreadsheet with that verified account as Editor after action-time
   confirmation of the permission grant. Do not make the spreadsheet public.
3. Build and run the model tests. Deploy only `reconcileOfficeVisitSheet` from the
   root configuration. Set OFFICE_VISIT_SHEET_SYNC_ENABLED=true only when access
   and backup verification are complete. Default is false.
4. First enabled run creates the Office Visits tab and backfills backend records.
   Match exported Task IDs and field values against backend audit; check follow-ups.
5. Verify an authorized Office save appears in the Sheet, a Sheet detail edit
   appears in Office, a new Sheet row creates exactly one task after repeated runs,
   and concurrent edits/invalid rows produce diagnostics without overwriting data.
6. Inspect the Google-rendered tab, preserve leading-zero phones and ISO dates,
   and verify the original tabs remain unchanged. Size the new tab columns as needed.

## Known limits and recovery

This source has local model tests; cloud integration and full crash/race testing
remain pending. It scans tasks and the dedicated tab once per cycle, suitable only
after checking the actual backend size against the 540-second runtime budget.
Per-record failures are recorded in `office_sheet_sync/error_<Task ID>`. No personal
visit fields are logged. Resolve conflicting values to agree before the next run.
Keep IDs and headers stable. Restore deleted sheet rows with their original IDs.
Disable the enabled parameter to stop all reconciliation without deleting records.
Sheets provides no compare-and-set on cell writes; a narrow edit/sort race remains
between the last row check and export. Require a controlled edit window for first
activation, and validate the importer end-to-end before enabling production sync.
