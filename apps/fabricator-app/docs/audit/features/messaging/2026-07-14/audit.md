# Fabricator Support Messaging Workflow Audit

Date: 2026-07-14
Audit ID: FAB-AUDIT-2026-07-14-004
Feature Scope: `features/messaging`

## Status

Overall status: **Amber**

## Strengths

- Messaging uses a real repository and separates local and remote data sources.
- Inbox and support messages load cached local data before remote refresh.
- Support thread creation and message sending are dedicated backend operations.

## Findings

### 1. Support delivery is polling-based

Support thread summary and support messages are fetched through a 3-second polling loop around callable endpoints.

### 2. Unread behavior is not yet mature

Inbox thread entities currently emit `unread: false` and `unreadCount: 0`, so the inbox is more of a conversation index than a real unread-state product.

### 3. Availability handling is solid

One thing this slice does well is user-state gating. The messaging repository actively checks whether the current user is allowed to access messaging before exposing the support conversation.

## Workflow Read

The support workflow is usable and architecturally cleaner than many ad hoc chat implementations, but it is not yet a true live messaging system.

## Recommended Next Actions

1. Move support summary and support message delivery away from periodic polling where possible.
2. Add real unread and read acknowledgement semantics.
3. Keep the local cache behavior, because it already provides a useful baseline for offline-friendly UX.

## Evidence

- `apps/fabricator-app/lib/features/messaging/data/repositories/messaging_repository_impl.dart`
- `apps/fabricator-app/lib/features/messaging/data/datasources/messaging_remote_datasource.dart`
- `apps/fabricator-app/lib/features/messaging/data/datasources/messaging_local_datasource.dart`
