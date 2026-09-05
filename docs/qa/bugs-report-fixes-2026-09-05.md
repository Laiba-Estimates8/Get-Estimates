# Bugs Report remediation - 5 September 2026

Source: the supplied 11-page Bugs Report.pdf. It contains five numbered issues: 01, 02, 03, 04, and 06; there is no separate Bug 05 entry.

| Report item | Root cause addressed | Verification |
| --- | --- | --- |
| 01 - Missing Designer projects | Upload completion did not refresh the shared workspace; refresh could rehydrate stale local state. | Pending final upload and device checks. |
| 02 - Missing Home projects | Same refresh gap; Latest 2 was hard-coded and errors looked empty. | Latest ordering test and device checks pending. |
| 03 - Description-save crash/failure | The card passed a Storage path as a document ID and saved after the editor closed. | Validation, failed-save, timeout and safe-close widget checks passed; actual card test pending. |
| 04 - Designer profile save | Avatar edit routes lost Designer context; save completion and session guards were incomplete. | Profile Cubit and full-payload Firestore rules checks pending. |
| 06 - Homeowner post missing from Bids | Feed loaded once; server filtered only the first 80 raw records. | Polling/account-isolation tests passed; emulator pagination test pending. |

## Verification completed
- Backend TypeScript build passed; 27 backend tests passed.
- Targeted Flutter analysis passed without issues.
- Android debug build passed; final build containing the card wiring repair is pending.

## Remaining checks
Focused Flutter tests, isolated Firebase permission/pagination checks, deployed-rule comparison, targeted marketplace rollout, and connected-device verification are still in progress. No claim of complete production verification is made at this stage.
