# Firebase TLS security remediation — 2026-11-04

No direct end-user change until rebuilt applications are distributed and installed.

## Advisory and scope

Official guidance: https://firebase.google.com/support/guides/compromised-emudhra-intermediate-ca

The eMudhra certificate compromise affects embedded TLS trust. The Firestore backend is not affected. Server configuration, rules deployments, and operating-system updates alone do not repair installed affected binaries.

Affected repository applications: Homeowner, Fabricator, and Office Suite. Before remediation, all three resolved `cloud_firestore 6.6.0` and `firebase_core 4.11.0`. Local Flutter was 3.44.1 / Dart 3.12.1; production-readiness CI used Flutter 3.47.0.

## Source changes

- Require Flutter >=3.47.8 and Dart >=3.13.7 <4.0.0 in all three applications.
- Use `cloud_firestore 6.10.2` and `firebase_core 4.15.2`, including the Windows Firestore fix and Apple SDK 12.19.3 backport.
- Align the other FlutterFire plugins within their existing major versions so their native Apple SDK dependencies agree.
- Use Flutter 3.47.8 in both production-readiness Flutter jobs.
- Pin both Homeowner Codemagic iOS workflows to Flutter 3.47.8 and refresh their CocoaPods dependencies before packaging.
- Refresh CocoaPods dependencies before the existing Fabricator iOS compilation gate.

Root Firebase configuration, rules, indexes, and storage policy were reviewed. These dependency changes introduce no collection, query, storage-path, permission, or backend-contract changes, so no shared Firebase policy deployment is required.

## Release procedure

Use the patched Flutter installation, not the old system Flutter. This session prepared `E:/flutter-security-3.47.8` at Flutter tag `3.47.8` (revision `737ba8f885dc774b53b442759999a312c9461e4e`), which reports Dart 3.13.7. The default `flutter` command still points to the older installation; call `E:/flutter-security-3.47.8/bin/flutter.bat` explicitly on this machine. Resolve packages with `flutter pub get`, then run analysis, tests, and release builds for each application.

## Validation evidence

- Tests above were executed in the shared working checkout, which contains unrelated Homeowner/Fabricator changes. They do not constitute validation of a clean security-only commit. Office Suite application source had no unrelated modifications at preparation time.
- `flutter pub get` completed successfully for all three applications with the patched SDK, regenerating their tracked Dart dependency locks.
- Confirmed resolved `cloud_firestore 6.10.2` and `firebase_core 4.15.2` for all three applications.
- Inspected the downloaded Firebase Core package: its Apple SDK declaration is 12.19.3 and its Windows CMake declaration is C++ SDK 13.13.1.
- Verified all nine selected FlutterFire plugin Swift package manifests declare Apple SDK 12.19.3; both modified CI YAML files parse successfully.
- SDK-pinned support packages (including test APIs, vector math, and localization dependencies) also moved as required by the Flutter upgrade.
- Completed Office Suite logs and interrupted-attempt logs are under `output/firebase-tls-2026-11-04/`. Empty logs from interrupted startup are not evidence of a successful check.
- Office Suite: 68 tests passed. Analysis exited 1 with 10 informational `prefer_initializing_formals` lints in untouched source; no analyzer errors or warnings were reported.
- Initial concurrent analysis/build attempts were stopped because the machine had less than 0.5 GB free physical memory. Checks were resumed sequentially; interrupted attempts are not successful validation.
- Homeowner full analysis was interrupted again after a prolonged run. It has no completed analyzer result. The initial Homeowner test run was also interrupted during native-hook startup; it is not counted as passed.
- Fabricator's focused SMS authentication use-case suite passed all 6 tests on the patched SDK.
- Fabricator's full suite reached 23 passing checks (including dependency injection, routing, account state, onboarding copy, and log redaction) before interruption; this is not a full-suite pass.
- The final focused Homeowner layout-plan check did not produce a result after an extended wait and was stopped. Homeowner tests and analysis therefore remain unverified.
- Android release packaging was interrupted during the resource-constrained attempt; no patched release APK is claimed. Fabricator/Office Suite release packaging was not run.
- Native iOS locks were not regenerated, and native iOS/desktop compilation and device Firestore/authentication checks were not run on this Windows machine.
- Source dependency/configuration remediation is complete; native release readiness remains unverified.
- The user subsequently authorized commit, push, and deployment. Office Suite Hosting deployment is complete; mobile distribution channel and native release gates remain outstanding. Execution evidence is recorded below.

## Release execution

- Security source commit: `97e601b07db527f9caca14be1710d46cbc0bb367` on `codex/admin-panel-new-ui`. The commit includes only the 16 security-related files and changelog changes; unrelated shared-checkout work was preserved.
- Git push failed: Git Credential Manager has no usable GitHub credentials (`Cannot prompt because user interactivity has been disabled`; `could not read Username`). The connected GitHub plugin also could not access `Safikhirki/Get-Estimates`. User sign-in has been requested; source is not claimed as pushed.
- Office Suite `flutter build web --release --no-pub` passed on Flutter 3.47.8. WebAssembly dry-run warnings from the existing image dependency did not prevent the standard JavaScript release build.
- Deployed only Firebase Hosting target `office-suite` / site `os-getestimates-pk` in project `get-estimates-pk`. Deployment configuration was generated from the committed root Firebase configuration; shared rules, functions, website, and admin targets were not deployed.
- Live URL: https://os-getestimates-pk.web.app
- At 2026-11-04 08:24:47 UTC (13:24:47 Asia/Karachi), `index.html`, `main.dart.js`, `flutter_bootstrap.js`, `flutter_service_worker.js`, and `version.json` all returned HTTP 200 and matched local SHA-256 hashes.
- Evidence: `docs/testing/evidence/2026-11-04-office-suite-firebase-tls-deployment.json`.
- Signed-in live workflows were not exercised. Native Homeowner/Fabricator/Office Suite binaries have not been published. Homeowner/Fabricator distribution-channel selection remains pending.

## Native release follow-up

On macOS, for each iOS application:

```sh
flutter pub get
cd ios
pod update --repo-update
cd ..
flutter build ios --release --no-codesign --no-pub
```

The checked-in pre-patch CocoaPods locks and Fabricator SwiftPM resolution snapshots require native regeneration on macOS. Commit the generated native locks after successful native resolution. Do not manually substitute native lock versions or checksums. For SwiftPM builds, resolve packages in Xcode and confirm `firebase-ios-sdk` resolves to 12.19.3 (or a separately validated patched version).

Build and distribute new Android/iOS/desktop binaries with new release build numbers through the existing release channels. Verify authentication and representative Firestore reads/writes on target devices, then encourage or require users to install the updated release. No app-store publication or live deployment is implied by these source changes.
