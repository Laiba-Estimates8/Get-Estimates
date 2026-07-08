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

- [ ] Create `lib/core/logging/` logging infrastructure
- [ ] Add common logger API with `debug`, `info`, `warn`, `error`
- [ ] Add shared metadata builders for `uid`, `route`, `feature`, and `traceId`
- [ ] Add redaction helpers

### Phase 2 - Route Logging

- [ ] Add a route observer or equivalent GoRouter hook
- [ ] Log all route navigation start and completion events
- [ ] Log redirects and blocked route attempts
- [ ] Capture both route path and semantic route name

### Phase 3 - Firestore Logging

- [ ] Add repository helpers for Firestore query and write logging
- [ ] Instrument `bid_projects` repository first
- [ ] Instrument profile, support, notifications, and auth repositories next
- [ ] Standardize permission-denied and not-found logging shape

### Phase 4 - HTTP Logging

- [ ] Add Dio or client interceptors where HTTP is used
- [ ] Log request start, success, and failure with duration
- [ ] Apply payload redaction consistently

### Phase 5 - State Logging

- [ ] Upgrade the Fabricator BLoC observer to structured state logs
- [ ] Log Cubit start, loading, success, empty, and error transitions
- [ ] Start with bids, projects, OTP, profile, and shell

### Phase 6 - Flow Correlation

- [ ] Add `traceId` generation for route-entry and user-triggered actions
- [ ] Propagate `traceId` into repository logs where practical
- [ ] Verify one bid flow can be followed end to end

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

## Agent Split

Use together with:

- `apps/fabricator-app/architecture/logging-agent-prompts/README.md`
- `apps/fabricator-app/architecture/logging-agent-prompts/DISPATCHER.md`

Recommended split:

1. Logger foundation + route observer
2. Firestore repository instrumentation for bids/projects
3. HTTP + auth/profile/support instrumentation
4. Cubit/BLoC + shell integration + trace verification
