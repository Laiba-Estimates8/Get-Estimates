# Dependency gate repair — 7 September 2026

## Scope

Follow-up to the supplied failed production audit at main commit `f5761de2268fac9836132df41c7f3895eb1f0286`. This run repairs and repeats the four failed gates, plus the reported Functions dependency warnings. It does not repeat or independently certify the other passing areas in that report.

The current HEAD matches that commit, but the working tree was already dirty when this run began (including admin, rules, changelog and audit work). Those changes were preserved. The earlier report's clean-worktree statement does not describe this run. No production deployment or customer data changes were performed. The existing extensions directory was not touched.

## Repair

- Ran `npm ci` in `backend/firebase/functions` to restore the locked dependency tree, including `sharp@0.35.4`.
- Ran `flutter pub get --enforce-lockfile` in `apps/fabricator-app` to regenerate local package resolution. Its Quill entries were already present at the start of this run; the supplied report describes an earlier dependency state. The Flutter lockfile was not changed by this repair.
- Added the narrow Functions override `qs: 6.16.0` and regenerated the lockfile. Only the qs version, resolved URL and integrity changed in the lockfile. Express and body-parser now resolve that patched version; no major dependency upgrade was performed.
- Reinstalled the final tree with `npm ci`; final npm audit reports zero vulnerabilities.

## Verification

| Gate | Result |
|---|---|
| Cloud Functions TypeScript build | PASS; also 31 backend tests pass on the final dependencies |
| Firebase emulator rules tests | PASS, all six configured suites on isolated ports; exit 0 |
| Fabricator Flutter analysis | PASS, no issues |
| Fabricator Flutter tests | PASS, all 249 tests |
| Cloud Functions npm audit | PASS, zero vulnerabilities |

The first emulator attempt passed initial suites but stopped on `UND_ERR_HEADERS_TIMEOUT` while loading Firestore rules. A second attempt found the default port occupied. The final run used isolated ports without concurrent Flutter tests and passed all six configured suites. A Java warning during emulator shutdown followed successful test-script exit and did not fail the run. Native Sharp image processing and nested qs parsing also passed smoke checks.

Logs: `output/dependency-audit-repair-2026-09-07/` (`npm-ci.log`, `pub-get.log`, `functions-tests-patched.log`, `flutter-analyze.log`, `flutter-tests.log`, `npm-audit-patched.json`, `rules-tests.log`, `rules-tests-final.log`, `rules-tests-isolated.log`).

## Reproducible preparation

Before running gates after a checkout or lockfile change, run `npm ci` in Functions and `flutter pub get --enforce-lockfile` in the Fabricator app. Then run the build/tests. Declared dependencies and lockfiles alone do not install node_modules or regenerate `.dart_tool/package_config.json`. Keep the emulator run separate from other heavy jobs on this PC if startup or rule-loading timeouts recur.

This result concerns local audit gates; it is not a signed-release, device, or production-deployment certification.
