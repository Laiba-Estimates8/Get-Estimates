# August attendance and Salary Logs modification report

Cutoff: **1 September 2026, 10:00 AM Pakistan time (05:00 UTC)**. Snapshot: **8 September 2026, approximately 00:30 PKT**. Scope is August payroll, as identified in the supplied conversation. Read-only investigation.

## Direct answer

**The records identify when the surviving documents were last modified, but do not identify who removed absences.** Ten surviving August attendance documents have native Firestore updateTime values after the cutoff; eight currently show Present and two Leave. Prior status is unavailable, so these are not proven Absent-to-Present/Leave transitions. A last-update time is not a complete sequence of edits.

## Every surviving August attendance document modified after the cutoff

Employee identifies the subject of the record, not the editor. Editor, editor IP, laptop name, previous status, and exact fields changed are unavailable for every row.

| Employee | Attendance day PKT | Current status | Last modified PKT | Document ID |
| --- | --- | --- | --- | --- |
| Test | 2026-08-31 | Present | 2026-09-01 12:12:21.631 | VpjSzToVUvMaFoaf6vXQ |
| Arfa Atique | 2026-08-06 | Leave | 2026-09-01 12:14:45.821 | DtAignuZIISMWnoxaKc6 |
| Arfa Atique | 2026-08-07 | Leave | 2026-09-01 12:14:46.775 | KICHD81NaZMKV2FC7yls |
| Tahoor zia | 2026-08-13 | Present | 2026-09-01 17:00:32.006 | AXViTfZbolasGHNUzlPA |
| Laiba Akram | 2026-08-29 | Present | 2026-09-02 08:56:18.867 | bdQh0rsdmrpvPc72LTmW |
| Syeda Tuba Batool | 2026-08-06 | Present | 2026-09-02 09:02:55.004 | 4YXeZUGOuV5NnqwupFlV |
| Arfa Atique | 2026-08-11 | Present | 2026-09-02 09:11:23.995 | i5CPdzsIr0SxI4RhbcN1 |
| Syeda Tuba Batool | 2026-08-04 | Present | 2026-09-03 08:47:03.123 | AeBOTaAiCio8ydRK5fe4 |
| Arfa Atique | 2026-08-10 | Present | 2026-09-03 09:27:54.667 | kD7qoZ1CbcWvf3CC8TZJ |
| Arfa Atique | 2026-08-08 | Present | 2026-09-04 10:13:42.848 | AyGqRRWKzfJN0k4TfZyj |

## Salary-record evidence

These are current stored amounts, not proven before/after changes and not necessarily the calculated UI deduction.

| Employee | Last salary-document modification PKT | After cutoff? | Saved salary Rs. | Saved absent deduction Rs. | Manual absent override |
| --- | --- | --- | --- | --- | --- |
| Hassan Sharif | 2026-08-31 20:09:35.358 | No | 75000 | 0 | false |
| Syeda Tuba Batool | 2026-09-01 09:52:15.792 | No | 35000 | 2692 | false |
| Arfa Atique | 2026-09-01 12:14:46.911 | Yes | 45000 | 0 | false |
| Safi Ullah Khan | 2026-09-07 12:43:04.957 | Yes | 120000 | 0 | false |
| Uzair Ahmed | 2026-09-01 09:57:56.995 | No | 45000 | 0 | false |
| Laiba Akram | 2026-09-01 09:50:03.019 | No | 35000 | 1346 | false |
| Tahoor zia | 2026-09-01 12:21:23.261 | Yes | 50000 | 1923 | false |

### Why the displayed deduction can disappear without a salary-record edit

Laiba: salary document last modified 1 September 09:50:03 PKT, saved absent deduction Rs. 1,346, manual override false. Her August 29 attendance document was later modified on 2 September 08:56:18 PKT and now shows Present.

Tuba: salary document last modified 1 September 09:52:15 PKT, saved absent deduction Rs. 2,692, manual override false. Her August 6 attendance document was later modified on 2 September 09:02:55 PKT and her August 4 document on 3 September 08:47:03 PKT; both now show Present.

Current resolvedAbsentDeduction in apps/office_suite/lib/utils/salary_calculation.dart uses the saved deduction only when manual override is true. Otherwise it calculates from current absence count and returns zero when absence count is zero. The prior live August UI showed zero absences for Laiba and Tuba. This is consistent with attendance-driven recalculation; it does not prove the earlier statuses or who changed them. The current source is not proof of every historical deployed version.

## What can and cannot establish the editor

- Native Firestore updateTime is authoritative for the latest surviving document write. The employee userId belongs to the person whose attendance/salary is being tracked; it must not be treated as the editor UID.
- The scoped attendance projection returned no general updatedBy, editedBy, modifiedBy, createdBy, or history values identifying these writes. Salary documents contain no general editor/before/after audit history.
- Root audit_logs contains only two June 24 error_resolved records, neither related to attendance or salary.
- The completed retained Cloud Logging search returned Identity Toolkit requests and Firestore index administration, not attendance/payroll document-write audit events. Login events do not link an account to a document write. No editor IP, location, or laptop can be assigned from login proximity.
- Database pointInTimeRecoveryEnablement is POINT_IN_TIME_RECOVERY_DISABLED and versionRetentionPeriod is 3600 seconds; earliestVersionTime during inspection was 2026-09-07T18:30:15.821061Z. The requested September 1 baseline is outside that retained version window. Separately retained exports/backups were not inspected.
- Deleted documents, previous versions, and intermediate modifications cannot be enumerated from this current-state scan. Absence removal could also involve duplicate records or computed attendance; this report does not claim ten deletion events.
- Initial date-only query was incomplete. Follow-up read scanned all 563 current attendance documents and selected 186 August records using checkIn first, then date, consistent with the application date-resolution order for the returned fields.

## Detailed current field values

Sanitized attendance/salary records, native creation/update timestamps, current stored fines and override flags are in the companion JSON. The JSON contains no authentication tokens or browser credential data. No production writes were performed.
