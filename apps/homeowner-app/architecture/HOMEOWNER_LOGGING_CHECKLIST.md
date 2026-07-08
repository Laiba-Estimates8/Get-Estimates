# Homeowner Logging Checklist

Last updated: `2026-07-08`
App: `apps/homeowner-app`

## Purpose

Use this checklist to move the homeowner app onto one consistent logging system built around `HomeownerLogger` for:

- app startup and bootstrap errors
- named-route navigation through `AppRouter.onGenerateRoute`
- auth and OTP flows
- shell and homeowner home-screen listeners
- notifications and notification routing
- messaging center and chat-related data flows
- projects, bids, and estimate-posting flows
- saved-estimate writes, deletes, and PDF share actions
- gallery and image-loading failures
- Cubit and BLoC state transitions
- shared trace and correlation ids

The target is operational debugging through one logger backend, not scattered `debugPrint` or `appDebugLog` output.

## Success Criteria

- Homeowner logs are colored and emitted through the `logger` package.
- `appDebugLog` and `appDebugStack` no longer write directly to `debugPrint`.
- Every homeowner route emits consistent start and complete logs with route name, path, feature, and `traceId`.
- Protected homeowner routes emit blocked-route logs before auth recovery flows open.
- Startup, auth, shell, notifications, messaging, projects, and estimate flows can be followed through a shared `traceId`.
- Sensitive values such as OTPs, tokens, phones, and identity-like fields are redacted consistently.

## Scope

In scope:

- `lib/core/logging/**`
- `lib/core/navigation/**` where route timing or trace hooks are needed
- `lib/app/router/**`
- `lib/core/utils/app_debug_log.dart`
- startup and monitoring paths in `lib/main.dart`
- homeowner Cubits and high-value data/service surfaces
- homeowner-specific planning artifacts under `apps/homeowner-app/architecture/`

Out of scope:

- fabricator app logging
- office suite logging
- shared backend schema changes
- homeowner router migration away from named routes

## Logging Event Families

### Route

- `route_navigate_start`
- `route_navigate_complete`
- `route_pop`
- `route_blocked`
- `route_first_frame`

Required fields:

- `routeName`
- `path`
- `fromRoute`
- `toRoute`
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

### Repository / Service

- `repository_load_start`
- `repository_load_success`
- `repository_load_error`
- `repository_write_start`
- `repository_write_success`
- `repository_write_error`

Required fields:

- `operation`
- `feature`
- `route`
- `uid`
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
- `uid`
- `route`
- `durationMs`
- `traceId`

### UI Action

- `ui_action`

Required fields:

- `action`
- `feature`
- `route`
- `traceId`

### State

- `bloc_state_change`
- `bloc_state_error`
- `cubit_watch_start`
- `cubit_watch_result`
- `cubit_watch_error`

Required fields:

- `owner`
- `feature`
- `traceId`

## Redaction Rules

- never log raw OTP values
- never log auth tokens or full authorization headers
- mask phone numbers where possible
- avoid raw CNIC, license, or identity payloads
- avoid dumping full estimate payloads or notification payload bodies if a summary field is enough

## Execution Order

### Phase 1 - Foundation

- [ ] Add `logger` package support to homeowner app
- [ ] Create `lib/core/logging/` homeowner logging infrastructure
- [ ] Add `HomeownerLogger` as the one shared entry point
- [ ] Add metadata shaping for `feature`, `route`, `uid`, and `traceId`
- [ ] Add redaction helpers and test coverage
- [ ] Redirect `appDebugLog` and `appDebugStack` into `HomeownerLogger`

### Phase 2 - Route Logging

- [ ] Add named-route logging around `AppRouter.onGenerateRoute`
- [ ] Log route start and route complete consistently
- [ ] Log route pop events
- [ ] Log protected-route blocks before auth prompt flow
- [ ] Preserve existing zero-duration transitions and visible route behavior

### Phase 3 - Startup, Auth, And Notification Logging

- [ ] Log startup and bootstrap failures in `main.dart`
- [ ] Log auth and OTP request/result/error flows
- [ ] Log homeowner auth gate prompt, dismissal, and resume behavior
- [ ] Log notification setup, token persistence, payload routing, and failure paths

### Phase 4 - Projects, Messaging, And Estimate Flow Logging

- [ ] Log homeowner projects and bid-view loading paths
- [ ] Log messaging-center and support-thread errors with structured fields
- [ ] Log estimate marketplace posting, save/delete, and share failures through structured events
- [ ] Log gallery and image-resolution failures through the shared logger

### Phase 5 - State Logging

- [ ] Add a homeowner Bloc observer
- [ ] Ensure the observer covers homeowner Cubits for:
  - auth phone entry
  - OTP verification
  - guest profile completion
  - notifications
  - profile
  - projects
  - bid project bids
  - AI chat
  - space designer

### Phase 6 - Trace Verification

- [ ] Add one automated trace-proof test
- [ ] Verify one homeowner route -> UI -> Cubit -> repository or service chain uses the same `traceId`
- [ ] Capture one live runtime flow manually after automated coverage is green

## Initial High-Priority Surfaces

- startup and splash resolution
- homeowner phone OTP and WhatsApp OTP
- shell home
- notifications
- homeowner projects and view-bid flow
- estimate marketplace posting
- messaging center

## Minimum Verification

- `flutter analyze`
- targeted `flutter test`
- manual run:
  - app launch
  - OTP send and verify
  - open shell tabs
  - open protected profile/help path
  - open projects or bid flow
  - trigger one estimate save or marketplace write

## Current Status Summary

- homeowner docs pack: planned
- homeowner logger foundation: partially started in working tree
- homeowner route logging: not complete
- homeowner state logging: not complete
- homeowner trace verification: not started

## Agent Split

Use together with:

- `apps/homeowner-app/architecture/logging-agent-prompts/README.md`
- `apps/homeowner-app/architecture/logging-agent-prompts/DISPATCHER.md`

Recommended split:

1. Logger foundation + route logging
2. Startup + auth + notifications
3. Projects + messaging + estimates + gallery
4. State logging + shell/profile integration + trace verification
