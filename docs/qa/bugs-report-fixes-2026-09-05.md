# Bugs Report remediation - 5 September 2026

Source: the supplied 11-page Bugs Report.pdf. It contains five numbered issues: 01, 02, 03, 04, and 06; there is no separate Bug 05 entry.

| Report item | Root cause addressed | Verification |
| --- | --- | --- |
| 01 - Missing Designer projects | Upload completion did not refresh the shared workspace; refresh could rehydrate stale local state. | Upload completion/replay and Projects widget tests passed. Live device upload remains unverified. |
| 02 - Missing Home projects | Same refresh gap; Latest 2 was hard-coded and errors looked empty. | Latest ordering and workspace tests passed. Device display verification remains pending. |
| 03 - Description-save crash/failure | The card passed a Storage path as a document ID and saved after the editor closed. | Editor validation, failed-save, timeout and safe-close tests passed. Actual card edit/retry test passed with the canonical document ID. |
| 04 - Designer profile save | Avatar edit routes lost Designer context; save completion and session guards were incomplete. | Profile Cubit tests and full-payload Firestore permission assertion passed, preserving projects and role. |
| 06 - Homeowner post missing from Bids | Feed loaded once; server filtered only the first 80 raw records. | Polling/account-isolation tests passed. Emulator callable returned the eligible request behind 81 unrelated records with estimate fields intact. |

## Verification completed
- Backend TypeScript build passed; 27 backend tests passed.
- Targeted Flutter analysis passed without issues.
- 37 focused Flutter tests passed across the regression suite and actual design-card interaction test.
- Final Android debug build passed, including the library-card repair. Device package metadata reported installation at 2026-09-05 13:33:11; subsequent device checks were interrupted by disconnection.
- APK: apps/fabricator-app/build/app/outputs/flutter-apk/app-debug.apk; SHA256: 851625E6B078AB2D70500E36BC65BE9EC8CD723B3813D9D0345C2C5214C647FA.
- Authenticated production rule comparison succeeded: deployed Firestore rules exactly match root firestore.rules. Ruleset: 418f447f-0bab-4b3c-b703-721ee9661ca6.
- Full Designer payload and marketplace pagination assertions passed in the emulator. The broader professional regression process later terminated at Storage verification with an emulator error; the complete suite is not reported as passing.

## Remaining checks
Targeted marketplace deployment and connected-device workflow verification remain incomplete. The initial deployment filter matched no function and changed nothing; the corrected codebase-qualified retry was blocked because Firebase subsequently reported no authorized accounts. No claim of complete production verification is made.
