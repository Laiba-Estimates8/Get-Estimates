# Office Suite Logging Checklist

Last updated: `2026-07-08`
App: `apps/office_suite`

## Purpose

Use this checklist to keep Office Suite on one structured logging system for:

- auth and sign-in bootstrap
- dashboard and module navigation
- Firestore reads, writes, and streams
- HTTP request and response probes
- attendance and salary operations
- messaging and HR flows
- vendor document upload and preview flows
- shared trace and correlation ids
- color-coded console output through the `logger` package

The target is operational debugging through `OfficeSuiteLogger`, not ad-hoc `debugPrint` calls or multiple competing logging entry points.

## Success Criteria

- Every Office Suite route and module switch can be traced by `fromRoute` and `toRoute`.
- Every touched Firestore request can be traced by query shape, result, failure, and duration where measurable.
- Every touched HTTP request can be traced by method, endpoint, status, and duration.
- Sensitive headers, tokens, OTP-like values, emails, phones, and document identifiers are redacted consistently.
- The same CTO or office-staff flow can be followed across route, UI, and repository/service logs through a shared `traceId`.
- Office Suite-owned `debugPrint` usage does not remain in active code.

## Scope

In scope:

- `lib/core/logging/**`
- dashboard shell and module navigation logging
- touched Firestore and HTTP-heavy Office Suite services and screens
- checklist and focused logging tests

Out of scope:

- homeowner app logging
- fabricator app logging
- admin-panel logging
- shared backend logging redesign

## Event Families

### Route

- `route_navigate_start`
- `route_navigate_complete`
- `route_pop`
- `route_blocked`

### Firestore

- `firestore_query_start`
- `firestore_query_success`
- `firestore_query_empty`
- `firestore_query_error`
- `firestore_write_start`
- `firestore_write_success`
- `firestore_write_error`
- `firestore_stream_subscribe`
- `firestore_stream_event`
- `firestore_stream_error`

### HTTP

- `http_request_start`
- `http_response_success`
- `http_response_error`

### UI

- `ui_action`

### State

- `cubit_state_change`
- `bloc_event_transition`
- `bloc_error`

### Generic

- `debug_log`

## Redaction Rules

- never log raw OTP values
- never log raw auth tokens or full authorization headers
- mask phone numbers where practical
- mask office emails unless the exact address is required for debugging
- avoid raw KYC, license, or storage-path dumps
- summarize large payloads instead of dumping full maps when possible

## Rollout Status

## Progress Snapshot

- Prompt pack and dispatcher setup: complete
- Logger foundation and redaction helpers: complete
- Route, dashboard, vendors, auth, HTTP, attendance, HR, messaging, and salary-log migration slices: implemented
- Logger-focused tests: added and exercised in targeted runs
- Full Office Suite migration confidence: mostly complete, with final verification still pending

Estimated migration completion: about `85%`

What remains before calling the migration fully complete:

- run a clean full-app `flutter analyze` after clearing the remaining blocked files
- run the full Office Suite test pass, not just logger-focused tests
- capture one real runtime trace from sign-in into a logged Office Suite workflow
- sanity-check deployed web behavior for document preview and structured console output

### Foundation

- [x] Add `OfficeSuiteLogger`
- [x] Add `LogMetadata`
- [x] Add `LogRedactor`
- [x] Back console output with the `logger` package
- [x] Add trace generation and activation helpers

### Current Migration Pass

- [x] Migrate existing `AppLogger` call sites to `OfficeSuiteLogger`
- [x] Add route logging helpers for module navigation
- [x] Remove Office Suite-owned `debugPrint` calls
- [x] Add focused redaction and trace tests
- [x] Remove the legacy `core/debug/app_logger.dart` entry point
- [ ] Finish full-app verification and runtime QA capture

### Priority Surfaces

- [x] auth and sign-in bootstrap
- [x] dashboard and module navigation
- [x] vendors and verification documents
- [x] attendance and salary logs
- [x] messaging and HR reach
- [x] live bid dashboards and KPI cards
- [x] API connections / HTTP probes

## Minimum Verification

- `flutter pub get`
- `flutter analyze`
- `flutter test`

Manual run:

- sign in as CTO
- open dashboard and confirm live bid/KPI logs
- open Vendors and a document modal
- open one messaging or HR screen
- confirm logs are structured and redacted

Current verification state:

- `flutter pub get`: completed during migration work
- targeted logger tests: completed in prior migration slices
- targeted analyze runs: completed for several owned slices
- full-app `flutter analyze`: still not the final green sign-off because blocked unrelated files were still reported in prior runs
- full runtime QA trace capture: still pending

## Next Pass

1. Clear the remaining analyzer blockers in `apps/office_suite/lib/main.dart` and `apps/office_suite/lib/modules/integrations/screens/api_connections_screen.dart`, then rerun full `flutter analyze`.
2. Run full `flutter test` for `apps/office_suite` to convert the current targeted confidence into full regression confidence.
3. Capture one live CTO runtime trace from sign-in into Vendors or Live Bids and attach the structured log excerpt for QA handoff.
4. Replace any low-signal string-only events with richer metadata where the production debugging value is clear.
5. Expand state-level structured logging only where Office Suite adds more Cubit or BLoC ownership later.
