# Fabricator Logging Checklist

Last updated: `2026-07-08`
App: `apps/fabricator-app`

## Purpose

Use this checklist to add one consistent logging system across the fabricator app for:

- page routing
- HTTP requests and responses
- Firestore reads, writes, and streams
- user-triggered actions
- Cubit and BLoC state transitions
- shared trace and correlation ids

The target is operational debugging, not noisy ad-hoc `debugPrint` usage.

## Success Criteria

- Every fabricator route transition can be traced by route name and path.
- Every Firestore request can be traced by query shape, result, failure, and duration.
- Every HTTP request can be traced by method, endpoint, status, and duration.
- Sensitive fields are redacted consistently.
- The same user flow can be followed across route logs, repository logs, and presentation-state logs through a shared `traceId`.
- Touched logging code stays inside feature-first or `core/` infrastructure boundaries.

## Scope

In scope:

- `lib/core/logging/**`
- `lib/core/router/**` only where logging hooks are required
- repository-level logging in fabricator features
- Cubit/BLoC observer improvements
- bootstrap wiring for logger initialization

Out of scope:

- homeowner app logging
- admin-panel logging
- broad analytics redesign
- backend schema or API redesign

## Logging Event Families

### Route

- `route_navigate_start`
- `route_navigate_complete`
- `route_redirect`
- `route_blocked`
- `route_pop`

Required fields:

- `routeName`
- `path`
- `fromRoute`
- `toRoute`
- `uid`
- `feature`
- `traceId`

### HTTP

- `http_request_start`
- `http_response_success`
- `http_response_error`

Required fields:

- `method`
- `url`
- `feature`
- `statusCode`
- `durationMs`
- `traceId`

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

Required fields:

- `collection`
- `documentPath` or `queryShape`
- `filters`
- `orderBy`
- `limit`
- `uid`
- `city`
- `route`
- `durationMs`
- `traceId`

### UI Action

- `ui_action`

Required fields:

- `action`
- `route`
- `feature`
- `uid`
- `traceId`

### State

- `cubit_state_change`
- `bloc_event`
- `bloc_error`

Required fields:

- `owner`
- `fromState`
- `toState`
- `feature`
- `traceId`

## Redaction Rules

- never log raw OTP values
- never log auth tokens or full authorization headers
- mask phone numbers where possible
- avoid raw CNIC, license, or KYC payload dumps
- summarize large Firestore or HTTP payloads instead of dumping them

## Execution Order

### Phase 1 - Foundation

- [x] Create `lib/core/logging/` logging infrastructure
- [x] Add common logger API with `debug`, `info`, `warn`, `error`
- [x] Add shared metadata builders for `uid`, `route`, `feature`, and `traceId`
- [x] Add redaction helpers

Delivered in code:

- `lib/core/logging/app_logger.dart`
- `lib/core/logging/fabricator_logger.dart`
- `lib/core/logging/log_metadata.dart`
- `lib/core/logging/log_redactor.dart`
- `lib/core/di/modules/core_dependencies.dart`

Verification notes:

- redaction unit coverage exists in `test/core/logging/log_redactor_test.dart`

### Phase 2 - Route Logging

- [x] Add a route observer or equivalent GoRouter hook
- [x] Log all route navigation start and completion events
- [x] Log redirects and blocked route attempts
- [x] Capture both route path and semantic route name

Delivered in code:

- `lib/core/logging/route_logging.dart`
- `lib/core/router/app_router.dart`
- route trace propagation through `lib/core/router/route_payloads.dart`

### Phase 3 - Firestore Logging

- [x] Add repository helpers for Firestore query and write logging
- [x] Instrument `bid_projects` repository first
- [x] Instrument profile, support, and auth repositories next
- [~] Standardize permission-denied and not-found logging shape

Delivered in code:

- `lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`
- `lib/features/profile/data/datasources/profile_remote_datasource.dart`
- `lib/features/profile/data/repositories/profile_repository_impl.dart`
- `lib/features/auth/data/repositories/firestore_auth_route_repository.dart`
- `lib/features/auth/data/datasources/phone_signup_profile_sync.dart`
- `lib/features/auth/data/datasources/fabricator_guest_profile_remote_datasource.dart`

Open gap:

- notifications-specific repository instrumentation was not visible in the current code scan
- failure logging shape is substantially improved, but not every repository appears to use one exact shared helper contract yet

### Phase 4 - HTTP Logging

- [~] Add Dio or client interceptors where HTTP is used
- [x] Log request start, success, and failure with duration
- [x] Apply payload redaction consistently

Delivered in code:

- `lib/features/auth/data/repositories/authentication_repository.dart`
- `lib/features/messaging/data/datasources/messaging_remote_datasource.dart`

Open gap:

- the current rollout uses direct logging inside repositories and data sources rather than one app-wide interceptor layer for every HTTP surface

### Phase 5 - State Logging

- [x] Upgrade the Fabricator BLoC observer to structured state logs
- [~] Log Cubit start, loading, success, empty, and error transitions
- [~] Start with bids, projects, OTP, profile, and shell

Delivered in code:

- `lib/shared/presentation/bloc_observer/app_bloc_observer.dart`
- shell interaction logging in:
  - `lib/features/shell/presentation/widgets/fabricator_bottom_nav.dart`
  - `lib/features/shell/presentation/pages/fabricator_interface_page.dart`
  - `lib/features/shell/presentation/cubit/fabricator_projects_cubit.dart`

Open gap:

- the observer logs state transitions centrally, but not every feature-specific Cubit appears to emit explicit semantic loading/success/empty action events yet

### Phase 6 - Flow Correlation

- [x] Add `traceId` generation for route-entry and user-triggered actions
- [x] Propagate `traceId` into repository logs where practical
- [~] Verify one bid flow can be followed end to end

Delivered in code:

- trace generation and activation in `lib/core/logging/fabricator_logger.dart`
- route-level activation in `lib/core/router/app_router.dart`
- trace propagation in route payloads and shell navigation surfaces

Open gap:

- the current code strongly suggests end-to-end traceability, but the checklist still needs a documented manual validation pass proving one bid flow from route entry through repository completion in live runtime logs

## Initial High-Priority Surfaces

- `Bid on Estimates`
- `My Projects`
- OTP entry and verification
- profile loading
- support chat loading

## Minimum Verification

- `flutter analyze`
- targeted `flutter test`
- manual run:
  - open shell
  - open bids
  - open projects
  - trigger one denied or empty Firestore path
  - confirm logs show route + request + result clearly

## Current Status Summary

- foundation: complete
- route logging: complete
- Firestore logging: mostly complete
- HTTP logging: mostly complete
- state logging: partial but materially improved
- trace correlation: mostly complete
- manual end-to-end verification evidence: still needed

## Suggested Next Pass

1. Add notifications logging to match bids, profile, auth, and support coverage.
2. Decide whether to keep repository-local HTTP logs or add a shared interceptor layer.
3. Capture one real `Bid on Estimates` trace from route open to Firestore success or denial and save it as a short verification note.

## Agent Split

Use together with:

- `apps/fabricator-app/architecture/logging-agent-prompts/README.md`
- `apps/fabricator-app/architecture/logging-agent-prompts/DISPATCHER.md`

Recommended split:

1. Logger foundation + route observer
2. Firestore repository instrumentation for bids/projects
3. HTTP + auth/profile/support instrumentation
4. Cubit/BLoC + shell integration + trace verification
