# Login/session proximity to August attendance modifications

All times are Pakistan Standard Time (UTC+05:00). Scope: the ten surviving August attendance records last modified after 1 September 2026 at 10:00 AM. Matched retained authentication events within 15 minutes before and after each latest document modification.

## Conclusion

**Editor identity remains unproven.** GetAccountInfo means a request using an existing authenticated session, not a new password login or a document edit. A nearby event does not establish that account performed the modification, and an account is not proof of the human operating it. More than one account was active around several changes, often on the same IP. No claim below assigns blame.

For Laiba and Tuba, current salary absentDeductionManualOverride is false. Their salary documents were last saved before the cutoff. The known subsequent writes are attendance document modifications; prior status and changed fields remain unavailable. No retained write event ties any login/session to these records.

## Relevant close session events

- Laiba, August 29 attendance, modified 2 September 08:56:18.867: SAFIULLAH GetAccountInfo at 08:55:47.244 (31.623 seconds before), IP 175.107.239.11. Tuba, Tahoor, and Arfa also have events in the surrounding 15-minute window.
- Tuba, August 6 attendance, modified 2 September 09:02:55.004: Tuba GetAccountInfo at 09:02:11.698 (43.306 seconds before), IP 175.107.239.11; Tahoor at 09:02:02.031, Arfa at 09:01:47.547, and SAFIULLAH at 08:55:47.244 also appear.
- Tuba, August 4 attendance, modified 3 September 08:47:03.123: Tuba GetAccountInfo at 08:46:57.538 (5.585 seconds before), IP 182.185.162.151. Arfa appears 11.895 seconds afterward and Tahoor 102.203 seconds afterward, both from 175.107.239.11. Neither proves who wrote the record.
- No fresh sign-in event was returned within the three windows above. Existing-session checks are not evidence that the sessions were newly established at these times.

## All ten modification windows

### Test — attendance 2026-08-31

Latest modification: **2026-09-01 12:12:21.631 PKT**. Document: `VpjSzToVUvMaFoaf6vXQ`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-01 11:57:34 | s.tubabatool@getestimates.pk | Existing-session account check | -887 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:05:48 | getestimates.pk@gmail.com | Existing-session account check | -393 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:05:50 | getestimates.pk@gmail.com | Existing-session account check | -391 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:06:48 | getestimates.pk@gmail.com | Existing-session account check | -333 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:09:01 | getestimates.pk@gmail.com | Existing-session account check | -200 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:11:53 | safiullah@getestimates.pk | Existing-session account check | -28 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:03 | test@getestimates.pk | Existing-session account check | -18 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:43 | safiullah@getestimates.pk | SignInWithPassword | +22 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:43 | safiullah@getestimates.pk | Existing-session account check | +22 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:14:35 | safiullah@getestimates.pk | Existing-session account check | +134 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:24:09 | safiullah@getestimates.pk | Existing-session account check | +708 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |

### Arfa Atique — attendance 2026-08-06

Latest modification: **2026-09-01 12:14:45.821 PKT**. Document: `DtAignuZIISMWnoxaKc6`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-01 12:05:48 | getestimates.pk@gmail.com | Existing-session account check | -537 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:05:50 | getestimates.pk@gmail.com | Existing-session account check | -535 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:06:48 | getestimates.pk@gmail.com | Existing-session account check | -477 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:09:01 | getestimates.pk@gmail.com | Existing-session account check | -344 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:11:53 | safiullah@getestimates.pk | Existing-session account check | -172 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:03 | test@getestimates.pk | Existing-session account check | -162 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:43 | safiullah@getestimates.pk | SignInWithPassword | -122 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:43 | safiullah@getestimates.pk | Existing-session account check | -122 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:14:35 | safiullah@getestimates.pk | Existing-session account check | -10 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:24:09 | safiullah@getestimates.pk | Existing-session account check | +564 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |

### Arfa Atique — attendance 2026-08-07

Latest modification: **2026-09-01 12:14:46.775 PKT**. Document: `KICHD81NaZMKV2FC7yls`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-01 12:05:48 | getestimates.pk@gmail.com | Existing-session account check | -538 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:05:50 | getestimates.pk@gmail.com | Existing-session account check | -536 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:06:48 | getestimates.pk@gmail.com | Existing-session account check | -478 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:09:01 | getestimates.pk@gmail.com | Existing-session account check | -345 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:11:53 | safiullah@getestimates.pk | Existing-session account check | -173 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:03 | test@getestimates.pk | Existing-session account check | -163 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:43 | safiullah@getestimates.pk | SignInWithPassword | -123 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:12:43 | safiullah@getestimates.pk | Existing-session account check | -123 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:14:35 | safiullah@getestimates.pk | Existing-session account check | -11 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 12:24:09 | safiullah@getestimates.pk | Existing-session account check | +563 | 175.107.239.11 | Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.6.2 Safari/605.1.15,gzip(gfe),gzip(gfe) |

### Tahoor zia — attendance 2026-08-13

Latest modification: **2026-09-01 17:00:32.006 PKT**. Document: `AXViTfZbolasGHNUzlPA`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-01 16:48:37 | safiullah@getestimates.pk | Existing-session account check | -714 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 16:49:15 | safiullah@getestimates.pk | Existing-session account check | -677 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 16:50:37 | safiullah@getestimates.pk | Existing-session account check | -595 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 16:51:14 | safiullah@getestimates.pk | Existing-session account check | -557 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-01 16:53:44 | safiullah@getestimates.pk | Existing-session account check | -408 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |

### Laiba Akram — attendance 2026-08-29

Latest modification: **2026-09-02 08:56:18.867 PKT**. Document: `bdQh0rsdmrpvPc72LTmW`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-02 08:55:47 | safiullah@getestimates.pk | Existing-session account check | -32 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:01:47 | arfaatique@getestimates.pk | Existing-session account check | +329 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:02:02 | tahoorzia@getestimates.pk | Existing-session account check | +343 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:02:11 | s.tubabatool@getestimates.pk | Existing-session account check | +353 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |

### Syeda Tuba Batool — attendance 2026-08-06

Latest modification: **2026-09-02 09:02:55.004 PKT**. Document: `4YXeZUGOuV5NnqwupFlV`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-02 08:55:47 | safiullah@getestimates.pk | Existing-session account check | -428 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:01:47 | arfaatique@getestimates.pk | Existing-session account check | -67 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:02:02 | tahoorzia@getestimates.pk | Existing-session account check | -53 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:02:11 | s.tubabatool@getestimates.pk | Existing-session account check | -43 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |

### Arfa Atique — attendance 2026-08-11

Latest modification: **2026-09-02 09:11:23.995 PKT**. Document: `i5CPdzsIr0SxI4RhbcN1`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-02 09:01:47 | arfaatique@getestimates.pk | Existing-session account check | -576 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:02:02 | tahoorzia@getestimates.pk | Existing-session account check | -562 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:02:11 | s.tubabatool@getestimates.pk | Existing-session account check | -552 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-02 09:18:36 | s.tubabatool@getestimates.pk | Existing-session account check | +432 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |

### Syeda Tuba Batool — attendance 2026-08-04

Latest modification: **2026-09-03 08:47:03.123 PKT**. Document: `AeBOTaAiCio8ydRK5fe4`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-03 08:46:57 | s.tubabatool@getestimates.pk | Existing-session account check | -6 | 182.185.162.151 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-03 08:47:15 | arfaatique@getestimates.pk | Existing-session account check | +12 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-03 08:48:45 | tahoorzia@getestimates.pk | Existing-session account check | +102 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-03 09:01:58 | s.tubabatool@getestimates.pk | Existing-session account check | +896 | 182.185.162.151 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |

### Arfa Atique — attendance 2026-08-10

Latest modification: **2026-09-03 09:27:54.667 PKT**. Document: `kD7qoZ1CbcWvf3CC8TZJ`.

No matched account authentication event within +/-15 minutes. Existing sessions can still perform writes; this is not proof of no activity.

### Arfa Atique — attendance 2026-08-08

Latest modification: **2026-09-04 10:13:42.848 PKT**. Document: `AyGqRRWKzfJN0k4TfZyj`.

| Event time PKT | Account | Recorded event | Offset from modification (seconds) | IP | Reported browser/OS |
| --- | --- | --- | --- | --- | --- |
| 2026-09-04 10:02:47 | getestimates.pk@gmail.com | Existing-session account check | -655 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |
| 2026-09-04 10:28:38 | safiullah@getestimates.pk | Existing-session account check | +895 | 175.107.239.11 | Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/152.0.0.0 Safari/537.36,gzip(gfe),gzip(gfe) |

## Method and limits

Source: previously retrieved Google Cloud Logging Identity Toolkit request events, all four pages (1,253 events before filtering), joined to current users account identities. Current roles are not historical role evidence. The fixed +/-15-minute window is for review, not causal attribution. It does not represent every account that may have held an active session. Events with no identifiable email/UID or no matched current user record were not attributed. No fresh production writes or account logins were performed for this correlation.
