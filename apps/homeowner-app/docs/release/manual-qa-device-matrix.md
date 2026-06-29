# Manual QA Device Matrix

## Goal

Run this checklist before store submission on real devices, not only simulators/emulators.

## Required Test Areas

- Login
- Signup
- Notification permission timing
- AR camera/location permission timing
- Chat/gallery upload
- Payment proof upload
- App restart
- Poor network
- Android real device
- iPhone real device

## Suggested Device Matrix

| Platform | Device Type | OS | Status | Notes |
| --- | --- | --- | --- | --- |
| Android | Real phone | Current major Android version | Pending | Required |
| Android | Real phone | One older supported Android version | Pending | Recommended |
| iPhone | Real iPhone | Current iOS version | Pending | Required |
| iPhone | Real iPhone | One older supported iOS 15+ version | Pending | Recommended |

## Test Cases

| Test Case | Android | iPhone | Notes |
| --- | --- | --- | --- |
| Existing user login | Pending | Pending | Test Google/Apple/phone flows as applicable |
| New signup flow | Pending | Pending | Validate onboarding and account creation |
| Notification permission not shown too early | Pending | Pending | Must not appear on first login screen |
| Notification permission shown from relevant flow only | Pending | Pending | Ensure no duplicate permission path |
| AR opens only after camera/location request at point of use | Pending | Pending | Validate deny/allow flows |
| Gallery upload from camera/photos | Pending | Pending | Confirm point-of-use permission behavior |
| Payment proof upload | Pending | Pending | Validate image/file upload success and failure |
| Chat send/receive basics | Pending | Pending | Confirm no crash and UI recovery |
| App restart while signed in | Pending | Pending | Confirm expected landing route |
| App restart after partial signup | Pending | Pending | Confirm graceful recovery |
| Poor/slow network behavior | Pending | Pending | Check retry/error states |
| Push notification open routing | Pending | Pending | Validate route opens correctly |
| Notification foreground behavior | Pending | Pending | Validate no duplicate or broken prompt |
| Logout and re-login | Pending | Pending | Confirm session reset works |

## Network Scenarios

- Good Wi-Fi
- Slow/unstable mobile hotspot
- Airplane mode / offline retry behavior
- Drop network during upload

## QA Sign-Off Notes

- Record exact device model and OS version.
- Record pass/fail and reproduction steps for failures.
- Capture screenshots/videos for any release-blocking issue.
- Do not mark release ready until all required rows are either passed or explicitly waived by product/engineering.
