# Homeowner Logging Checklist

Last updated: `2026-07-08`
App: `apps/homeowner-app`

## Purpose

Use this checklist to track the homeowner app migration onto one consistent logging system built around `HomeownerLogger` for:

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

The target is operational debugging through one logger backend, not scattered `debugPrint` output or long-term legacy-style `appDebugLog` message strings.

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

- [x] Add `logger` package support to homeowner app
- [x] Create `lib/core/logging/` homeowner logging infrastructure
- [x] Add `HomeownerLogger` as the one shared entry point
- [x] Add metadata shaping for `feature`, `route`, `uid`, and `traceId`
- [x] Add redaction helpers and test coverage
- [x] Redirect `appDebugLog` and `appDebugStack` into `HomeownerLogger`

Delivered in code:

- `lib/core/logging/homeowner_logger.dart`
- `lib/core/logging/log_metadata.dart`
- `lib/core/logging/log_redactor.dart`
- `lib/core/utils/app_debug_log.dart`
- `test/core/logging/homeowner_logger_test.dart`

### Phase 2 - Route Logging

- [x] Add named-route logging around `AppRouter.onGenerateRoute`
- [x] Log route start and route complete consistently
- [x] Log route pop events
- [x] Log protected-route blocks before auth prompt flow
- [x] Preserve existing zero-duration transitions and visible route behavior

Delivered in code:

- `lib/core/logging/route_logging.dart`
- `lib/app/router/app_router.dart`
- `lib/core/navigation/route_to_frame_instrumentation.dart`
- `lib/features/shell/presentation/widgets/homeowner_protected_route_gate.dart`
- `test/core/logging/route_logging_test.dart`

### Phase 3 - Startup, Auth, And Notification Logging

- [x] Log startup and bootstrap failures in `main.dart`
- [x] Log auth and OTP request/result/error flows
- [x] Log homeowner auth gate prompt, dismissal, and resume behavior
- [x] Log notification setup, token persistence, payload routing, and failure paths

Delivered in code:

- `lib/main.dart`
- `lib/app/startup/splash_page.dart`
- `lib/features/auth/**`
- `lib/core/services/notification_service.dart`
- `lib/features/notifications/application/homeowner_notification_navigation.dart`

Open gap:

- some core startup service paths still emit legacy-style `appDebugLog(...)` strings that now flow through `HomeownerLogger.dev(...)` rather than fully structured event maps

### Phase 4 - Projects, Messaging, And Estimate Flow Logging

- [x] Log homeowner projects and bid-view loading paths
- [x] Log messaging-center and support-thread errors with structured fields
- [x] Log estimate marketplace posting, save/delete, and share failures through structured events
- [x] Log gallery and image-resolution failures through the shared logger

Delivered in code:

- `lib/features/projects/data/repositories/firestore_homeowner_projects_repository.dart`
- `lib/features/bid_projects/data/repositories/firestore_bid_projects_repository.dart`
- `lib/features/messaging/data/repositories/homeowner_messaging_center.dart`
- `lib/features/messaging/data/repositories/homeowner_support_chat_repository.dart`
- `lib/features/estimates/**`
- `lib/features/inspiration_gallery/**`
- `lib/core/images/firestore_image_uri_resolver.dart`

Open gap:

- some shell home-page listeners still rely more on targeted error logging than full semantic event-family coverage

### Phase 5 - State Logging

- [x] Add a homeowner Bloc observer
- [~] Ensure the observer covers homeowner Cubits for:
  - auth phone entry
  - OTP verification
  - guest profile completion
  - notifications
  - profile
  - projects
  - bid project bids
  - AI chat
  - space designer

Delivered in code:

- `lib/shared/presentation/bloc_observer/homeowner_app_bloc_observer.dart`
- `lib/app/app.dart`
- explicit profile and edit-profile Cubit logs in:
  - `lib/features/profile/presentation/cubit/homeowner_profile_cubit.dart`
  - `lib/features/profile/presentation/cubit/homeowner_edit_profile_cubit.dart`

Open gap:

- the global observer is active, but not every homeowner Cubit surface appears to emit semantic `cubit_watch_*` style events beyond the profile and notifications lanes
- shell and profile UI actions are covered, and notifications now emit semantic watch/result events, but projects and some auth Cubits could still use more explicit semantic state-result events if the team wants parity with the fabricator pass

### Phase 6 - Trace Verification

- [x] Add one automated trace-proof test
- [x] Verify one homeowner route -> UI -> Cubit -> repository or service chain uses the same `traceId`
- [x] Add a second automated trace-proof over a different homeowner surface
- [~] Capture one live runtime flow manually after automated coverage is green

Delivered in code:

- `test/features/profile/presentation/homeowner_profile_trace_test.dart`
- `test/features/shell/presentation/homeowner_shell_trace_test.dart`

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

- homeowner docs pack: complete
- homeowner logger foundation: complete
- homeowner route logging: complete
- homeowner startup/auth/notifications logging: complete for the primary touched surfaces
- homeowner notification semantic Cubit logging: complete for the primary touched surfaces
- homeowner projects/messaging/estimate/gallery logging: complete for the primary touched surfaces
- homeowner shell logging: complete for the primary touched surfaces, with some optional semantic expansion still possible
- homeowner state logging: materially improved, with observer + profile + notifications lanes complete and some semantic coverage still optional
- homeowner automated trace verification: complete across profile and shell proof tests
- homeowner manual runtime trace capture: still recommended
- homeowner legacy debug bridge cleanup: now mostly narrowed to a smaller startup/core-service pass plus any optional semantic expansions

## Agent Split

Use together with:

- `apps/homeowner-app/architecture/logging-agent-prompts/README.md`
- `apps/homeowner-app/architecture/logging-agent-prompts/DISPATCHER.md`

Current completion status:

1. Logger foundation + route logging: completed
2. Startup + auth + notifications: completed
3. Projects + messaging + estimates + gallery: completed
4. State logging + shell/profile integration + trace verification: completed

## Suggested Next Pass

1. Convert the remaining high-noise `appDebugLog(...)` surfaces in onboarding, gallery presentation, checkout stores, and selected shell listeners into structured `HomeownerLogger` events.
2. Decide whether more homeowner Cubits should emit semantic `cubit_watch_*` or `ui_action` events beyond the profile and shell surfaces already covered.
3. Capture one live homeowner runtime trace on device or emulator for OTP, notifications, or project opening to complement the automated profile trace proof.
